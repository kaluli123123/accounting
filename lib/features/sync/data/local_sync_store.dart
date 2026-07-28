import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/sync_models.dart';
import '../domain/sync_repository.dart';

part 'local_ledger_sync.dart';
part 'local_ledger_payloads.dart';

/// Drift 同步基础设施：业务仓库在现有事务内写 outbox，同步引擎从这里认领、
/// 确认或记录冲突。所有方法都只操作本地数据库，不依赖 Firebase 可用性。
class LocalSyncStore implements SyncMutationRecorder {
  LocalSyncStore(this._db);

  final AppDatabase _db;
  int _remoteApplyDepth = 0;
  int _idSequence = 0;

  @override
  bool get isApplyingRemote => _remoteApplyDepth > 0;

  /// 在明确的远端应用门禁内执行本地写入，使业务仓库不会把同一远端变更
  /// 再次写回 outbox。
  Future<T> runApplyingRemote<T>(Future<T> Function() action) async {
    _remoteApplyDepth++;
    try {
      return await action();
    } finally {
      _remoteApplyDepth--;
    }
  }

  /// 将业务变更追加到持久化 outbox。同一实体尚未上传的连续操作会折叠成
  /// 最终操作，但保留首次操作的 base revision 以维持并发检查语义。
  @override
  Future<void> enqueueMutation({
    required SyncEntityType entityType,
    required String entityId,
    required SyncOperation operation,
    required SyncScopeType scopeType,
    String? scopeId,
    Map<String, Object?>? payload,
  }) async {
    if (isApplyingRemote) {
      return;
    }
    _validateScope(scopeType, scopeId);
    if (operation == SyncOperation.fullResync) {
      if (entityType != SyncEntityType.fullLedger) {
        throw ArgumentError.value(
          entityType,
          'entityType',
          'fullResync requires fullLedger',
        );
      }
      await _db.delete(_db.syncOutbox).go();
    }
    final payloadJson = payload == null ? null : jsonEncode(payload);
    final existing = await _findPendingMutation(
      entityType: entityType,
      entityId: entityId,
      scopeType: scopeType,
      scopeId: scopeId,
    );
    if (existing != null) {
      await (_db.update(
        _db.syncOutbox,
      )..where((table) => table.id.equals(existing.id))).write(
        SyncOutboxCompanion(
          operation: Value(operation.name),
          payloadJson: Value(payloadJson),
          attemptCount: const Value(0),
          lastError: const Value(null),
          nextAttemptAt: const Value(null),
        ),
      );
      return;
    }

    final metadata = await getMetadata(
      entityType: entityType,
      entityId: entityId,
      scopeType: scopeType,
      scopeId: scopeId,
    );
    final createdAt = DateTime.now().toUtc();
    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: _newId('sync', createdAt),
            entityType: entityType.name,
            entityId: entityId,
            operation: operation.name,
            scopeType: scopeType.name,
            scopeId: Value(scopeId),
            baseRevision: Value(metadata?.revision ?? 0),
            payloadJson: Value(payloadJson),
            createdAt: createdAt,
          ),
        );
  }

  /// 结构化恢复完成后写入一个可合并的全量重同步标记。
  Future<void> enqueueFullResync({
    SyncScopeType scopeType = SyncScopeType.local,
    String? scopeId,
  }) {
    return enqueueMutation(
      entityType: SyncEntityType.fullLedger,
      entityId: 'ledger',
      operation: SyncOperation.fullResync,
      scopeType: scopeType,
      scopeId: scopeId,
    );
  }

  /// 返回已到重试时间且不存在未解决冲突的待上传操作，按创建时间排序。
  Future<List<SyncOutboxItem>> getPending({int limit = 100}) async {
    final now = DateTime.now().toUtc();
    final conflicts = await getUnresolvedConflicts();
    final query = _db.select(_db.syncOutbox)
      ..where(
        (table) =>
            table.nextAttemptAt.isNull() |
            table.nextAttemptAt.isSmallerOrEqualValue(now),
      )
      ..orderBy([(table) => OrderingTerm.asc(table.createdAt)])
      ..limit(limit + conflicts.length);
    final rows = await query.get();
    final blocked = conflicts
        .map(
          (conflict) => _identityKey(
            conflict.entityType,
            conflict.entityId,
            conflict.scopeType,
            conflict.scopeId,
          ),
        )
        .toSet();
    return rows
        .map(_outboxFromRow)
        .where(
          (item) => !blocked.contains(
            _identityKey(
              item.entityType,
              item.entityId,
              item.scopeType,
              item.scopeId,
            ),
          ),
        )
        .take(limit)
        .toList(growable: false);
  }

  /// 上传成功后原子推进实体 revision 并删除对应 outbox。即使进程在远端
  /// 提交后退出，下一次上传也会由远端 revision 检查转成幂等确认或冲突。
  Future<void> confirmUploaded({
    required SyncOutboxItem item,
    required int newRevision,
    DateTime? remoteUpdatedAt,
  }) async {
    if (newRevision <= item.baseRevision) {
      throw ArgumentError.value(
        newRevision,
        'newRevision',
        'must be greater than baseRevision',
      );
    }
    await _db.transaction(() async {
      final current = await (_db.select(
        _db.syncOutbox,
      )..where((table) => table.id.equals(item.id))).getSingleOrNull();
      await _upsertMetadata(
        entityType: item.entityType,
        entityId: item.entityId,
        scopeType: item.scopeType,
        scopeId: item.scopeId,
        revision: newRevision,
        remoteUpdatedAt: remoteUpdatedAt,
      );
      if (current == null) {
        return;
      }
      final unchanged =
          current.operation == item.operation.name &&
          current.payloadJson == item.payloadJson;
      if (unchanged) {
        await (_db.delete(
          _db.syncOutbox,
        )..where((table) => table.id.equals(item.id))).go();
        return;
      }
      await _replaceCommittedOutbox(current, newBaseRevision: newRevision);
    });
  }

  /// 服务端已经确认同一 mutation ID 的旧 payload、而本地该行已被后续编辑
  /// 合并时，轮换 mutation ID 并把远端 revision 作为新基线，避免误删新改动。
  Future<void> rebaseOutboxAfterRemoteCommit({
    required SyncOutboxItem item,
    required int remoteRevision,
  }) async {
    await _db.transaction(() async {
      final current = await (_db.select(
        _db.syncOutbox,
      )..where((table) => table.id.equals(item.id))).getSingleOrNull();
      if (current == null) {
        return;
      }
      await _upsertMetadata(
        entityType: item.entityType,
        entityId: item.entityId,
        scopeType: item.scopeType,
        scopeId: item.scopeId,
        revision: remoteRevision,
      );
      await _replaceCommittedOutbox(current, newBaseRevision: remoteRevision);
    });
  }

  /// 远端记录成功应用到本地业务表后，在同一 Drift 事务内登记 revision。
  /// 调用方必须把此方法放在 [runApplyingRemote] 和业务写入的事务边界内。
  Future<void> registerRemoteRevision({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String scopeId,
    required int revision,
    DateTime? remoteUpdatedAt,
  }) {
    return _upsertMetadata(
      entityType: entityType,
      entityId: entityId,
      scopeType: scopeType,
      scopeId: scopeId,
      revision: revision,
      remoteUpdatedAt: remoteUpdatedAt,
    );
  }

  /// 读取某实体当前已确认的远端 revision。
  Future<SyncMetadataRow?> getMetadata({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    String? scopeId,
  }) {
    final query = _db.select(_db.syncMetadata)
      ..where(
        (table) =>
            table.entityType.equals(entityType.name) &
            table.entityId.equals(entityId) &
            table.scopeType.equals(scopeType.name) &
            _nullableEquals(table.scopeId, scopeId),
      );
    return query.getSingleOrNull();
  }

  /// 记录上传失败并安排指数退避；错误文本仅供状态页说明真实失败原因，
  /// 不会删除或伪造已完成状态。
  Future<void> markFailed(String outboxId, Object error) async {
    final query = _db.select(_db.syncOutbox)
      ..where((table) => table.id.equals(outboxId));
    final row = await query.getSingleOrNull();
    if (row == null) {
      return;
    }
    final attempts = row.attemptCount + 1;
    final delaySeconds = 1 << attempts.clamp(1, 8);
    await (_db.update(
      _db.syncOutbox,
    )..where((table) => table.id.equals(outboxId))).write(
      SyncOutboxCompanion(
        attemptCount: Value(attempts),
        lastError: Value(error.toString()),
        nextAttemptAt: Value(
          DateTime.now().toUtc().add(Duration(seconds: delaySeconds)),
        ),
      ),
    );
  }

  /// 清除重试延迟，让用户的"立即重试"动作重新处理所有失败项。
  Future<void> retryFailedNow() {
    return (_db.update(
      _db.syncOutbox,
    )..where((table) => table.lastError.isNotNull())).write(
      const SyncOutboxCompanion(
        lastError: Value(null),
        nextAttemptAt: Value(null),
      ),
    );
  }

  /// 保存 revision 冲突的本地与远端快照，并移除对应上传项，避免自动重试
  /// 覆盖任一版本；用户选择后才会生成新的 outbox。
  Future<SyncConflict> createConflict({
    required SyncOutboxItem localItem,
    required int remoteRevision,
    Map<String, Object?>? remotePayload,
  }) async {
    final detectedAt = DateTime.now().toUtc();
    final id = _newId('conflict', detectedAt);
    final row = SyncConflictsCompanion.insert(
      id: id,
      entityType: localItem.entityType.name,
      entityId: localItem.entityId,
      scopeType: localItem.scopeType.name,
      scopeId: Value(localItem.scopeId),
      localOperation: Value(localItem.operation.name),
      localPayloadJson: Value(localItem.payloadJson),
      remotePayloadJson: Value(
        remotePayload == null ? null : jsonEncode(remotePayload),
      ),
      localRevision: localItem.baseRevision,
      remoteRevision: remoteRevision,
      detectedAt: detectedAt,
    );
    await _db.transaction(() async {
      await _db.into(_db.syncConflicts).insert(row);
      await (_db.delete(
        _db.syncOutbox,
      )..where((table) => table.id.equals(localItem.id))).go();
    });
    return SyncConflict(
      id: id,
      entityType: localItem.entityType,
      entityId: localItem.entityId,
      scopeType: localItem.scopeType,
      scopeId: localItem.scopeId,
      localOperation: localItem.operation,
      localPayloadJson: localItem.payloadJson,
      remotePayloadJson: remotePayload == null
          ? null
          : jsonEncode(remotePayload),
      localRevision: localItem.baseRevision,
      remoteRevision: remoteRevision,
      detectedAt: detectedAt,
    );
  }

  /// 返回仍等待用户选择的冲突，按发现时间排序。
  Future<List<SyncConflict>> getUnresolvedConflicts() async {
    final query = _db.select(_db.syncConflicts)
      ..where((table) => table.resolution.isNull())
      ..orderBy([(table) => OrderingTerm.asc(table.detectedAt)]);
    final rows = await query.get();
    return rows.map(_conflictFromRow).toList(growable: false);
  }

  /// 记录用户的冲突选择。保留本地时，以远端 revision 为新基线重新入队；
  /// 使用远端时由同步引擎先应用远端 payload，再调用此方法完成留痕。
  Future<void> resolveConflict(
    String conflictId,
    SyncConflictResolution resolution,
  ) async {
    await _db.transaction(() async {
      final query = _db.select(_db.syncConflicts)
        ..where((table) => table.id.equals(conflictId));
      final conflict = await query.getSingleOrNull();
      if (conflict == null) {
        throw StateError('Sync conflict does not exist: $conflictId');
      }
      if (conflict.resolution != null) {
        return;
      }
      if (resolution == SyncConflictResolution.keepLocal) {
        final createdAt = DateTime.now().toUtc();
        await _db
            .into(_db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                id: _newId('sync', createdAt),
                entityType: conflict.entityType,
                entityId: conflict.entityId,
                operation: conflict.localOperation,
                scopeType: conflict.scopeType,
                scopeId: Value(conflict.scopeId),
                baseRevision: Value(conflict.remoteRevision),
                payloadJson: Value(conflict.localPayloadJson),
                createdAt: createdAt,
              ),
            );
      }
      await (_db.update(
        _db.syncConflicts,
      )..where((table) => table.id.equals(conflictId))).write(
        SyncConflictsCompanion(
          resolution: Value(resolution.name),
          resolvedAt: Value(DateTime.now().toUtc()),
        ),
      );
    });
  }

  /// 监听本地持久化同步状态，供上层叠加 Firebase 可用性和正在同步状态。
  Stream<SyncSummary> watchLocalSummary() {
    return _db
        .customSelect(
          '''
SELECT
  (SELECT COUNT(*) FROM sync_outbox) AS pending_count,
  (SELECT COUNT(*) FROM sync_conflicts WHERE resolution IS NULL)
    AS conflict_count,
  (SELECT MAX(last_synced_at) FROM sync_metadata) AS last_synced_at,
  (SELECT last_error FROM sync_outbox
    WHERE last_error IS NOT NULL
    ORDER BY created_at DESC LIMIT 1) AS last_error
''',
          readsFrom: {_db.syncOutbox, _db.syncConflicts, _db.syncMetadata},
        )
        .watchSingle()
        .map((row) {
          final conflictCount = row.read<int>('conflict_count');
          final pendingCount = row.read<int>('pending_count');
          final lastError = row.readNullable<String>('last_error');
          return SyncSummary(
            status: conflictCount > 0
                ? SyncStatus.conflict
                : lastError != null
                ? SyncStatus.error
                : pendingCount > 0
                ? SyncStatus.queued
                : SyncStatus.idle,
            pendingCount: pendingCount,
            conflictCount: conflictCount,
            lastSyncedAt: row.readNullable<DateTime>('last_synced_at'),
            lastError: lastError,
          );
        });
  }

  Future<void> _upsertMetadata({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String? scopeId,
    required int revision,
    DateTime? remoteUpdatedAt,
  }) {
    _validateScope(scopeType, scopeId);
    final now = DateTime.now().toUtc();
    return _db
        .into(_db.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            entityType: entityType.name,
            entityId: entityId,
            scopeType: scopeType.name,
            scopeId: Value(scopeId),
            revision: Value(revision),
            remoteUpdatedAt: Value(remoteUpdatedAt),
            lastSyncedAt: Value(now),
          ),
        );
  }

  Future<SyncOutboxRow?> _findPendingMutation({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String? scopeId,
  }) {
    final query = _db.select(_db.syncOutbox)
      ..where(
        (table) =>
            table.entityType.equals(entityType.name) &
            table.entityId.equals(entityId) &
            table.scopeType.equals(scopeType.name) &
            _nullableEquals(table.scopeId, scopeId),
      )
      ..orderBy([(table) => OrderingTerm.asc(table.createdAt)])
      ..limit(1);
    return query.getSingleOrNull();
  }

  Future<void> _replaceCommittedOutbox(
    SyncOutboxRow current, {
    required int newBaseRevision,
  }) async {
    final createdAt = DateTime.now().toUtc();
    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: _newId('sync', createdAt),
            entityType: current.entityType,
            entityId: current.entityId,
            operation: current.operation,
            scopeType: current.scopeType,
            scopeId: Value(current.scopeId),
            baseRevision: Value(newBaseRevision),
            payloadJson: Value(current.payloadJson),
            createdAt: createdAt,
          ),
        );
    await (_db.delete(
      _db.syncOutbox,
    )..where((table) => table.id.equals(current.id))).go();
  }

  Expression<bool> _nullableEquals(
    GeneratedColumn<String> column,
    String? value,
  ) {
    return value == null ? column.isNull() : column.equals(value);
  }

  SyncOutboxItem _outboxFromRow(SyncOutboxRow row) {
    return SyncOutboxItem(
      id: row.id,
      entityType: SyncEntityType.values.byName(row.entityType),
      entityId: row.entityId,
      operation: SyncOperation.values.byName(row.operation),
      scopeType: SyncScopeType.values.byName(row.scopeType),
      scopeId: row.scopeId,
      baseRevision: row.baseRevision,
      payloadJson: row.payloadJson,
      createdAt: row.createdAt,
      attemptCount: row.attemptCount,
      lastError: row.lastError,
      nextAttemptAt: row.nextAttemptAt,
    );
  }

  SyncConflict _conflictFromRow(SyncConflictRow row) {
    return SyncConflict(
      id: row.id,
      entityType: SyncEntityType.values.byName(row.entityType),
      entityId: row.entityId,
      scopeType: SyncScopeType.values.byName(row.scopeType),
      scopeId: row.scopeId,
      localOperation: SyncOperation.values.byName(row.localOperation),
      localPayloadJson: row.localPayloadJson,
      remotePayloadJson: row.remotePayloadJson,
      localRevision: row.localRevision,
      remoteRevision: row.remoteRevision,
      detectedAt: row.detectedAt,
      resolution: row.resolution == null
          ? null
          : SyncConflictResolution.values.byName(row.resolution!),
      resolvedAt: row.resolvedAt,
    );
  }

  void _validateScope(SyncScopeType scopeType, String? scopeId) {
    if (scopeType == SyncScopeType.local && scopeId != null) {
      throw ArgumentError.value(
        scopeId,
        'scopeId',
        'local scope must not have an id',
      );
    }
    if (scopeType != SyncScopeType.local &&
        (scopeId == null || scopeId.isEmpty)) {
      throw ArgumentError.value(
        scopeId,
        'scopeId',
        'remote scope requires an id',
      );
    }
  }

  String _identityKey(
    SyncEntityType entityType,
    String entityId,
    SyncScopeType scopeType,
    String? scopeId,
  ) {
    return '${entityType.name}\u0000$entityId\u0000'
        '${scopeType.name}\u0000${scopeId ?? ''}';
  }

  String _newId(String prefix, DateTime timestamp) {
    _idSequence++;
    return '${prefix}_${timestamp.microsecondsSinceEpoch}_$_idSequence';
  }
}
