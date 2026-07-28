part of 'local_sync_store.dart';

/// [LocalSyncStore] 中与业务表快照、scope 路由和远端落库相关的实现。
/// 独立成 part 是为了让基础 outbox 文件保持可读，同时共享同一私有事务门禁。
extension LocalLedgerSync on LocalSyncStore {
  /// 将纯本地访客期间积累的 outbox 认领到当前云身份。共同账户及其流水
  /// 只有在能够确定家庭 ID 时才认领，否则继续留在 local 队列。
  Future<void> claimLocalOutbox(String uid, {String? householdId}) async {
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'must not be empty');
    }
    await _db.transaction(() async {
      final rows =
          await (_db.select(_db.syncOutbox)..where(
                (table) => table.scopeType.equals(SyncScopeType.local.name),
              ))
              .get();
      for (final row in rows) {
        final item = _outboxFromRow(row);
        final payload = _decodePayload(item.payloadJson);
        final scope = await _resolveScope(
          item.entityType,
          payload,
          uid: uid,
          householdId: householdId,
        );
        if (scope == null) {
          continue;
        }
        await (_db.update(
          _db.syncOutbox,
        )..where((table) => table.id.equals(row.id))).write(
          SyncOutboxCompanion(
            scopeType: Value(scope.type.name),
            scopeId: Value(scope.id),
          ),
        );
      }
    });
  }

  /// 把结构化恢复产生的单个 full-resync 标记展开为当前所有业务实体的
  /// upsert，并保留暂时无法确定家庭 ID 的共同数据，避免误传到个人路径。
  Future<void> expandFullResync(
    SyncOutboxItem marker, {
    required String uid,
    String? householdId,
  }) async {
    if (marker.operation != SyncOperation.fullResync ||
        marker.entityType != SyncEntityType.fullLedger) {
      throw ArgumentError.value(marker.id, 'marker', 'must be fullResync');
    }
    await _db.transaction(() async {
      await (_db.delete(
        _db.syncOutbox,
      )..where((table) => table.id.equals(marker.id))).go();
      final entities = await _readAllLocalEntities();
      for (final entity in entities) {
        final scope = await _resolveScope(
          entity.entityType,
          entity.payload,
          uid: uid,
          householdId: householdId,
        );
        await enqueueMutation(
          entityType: entity.entityType,
          entityId: entity.entityId,
          operation: SyncOperation.upsert,
          scopeType: scope?.type ?? SyncScopeType.local,
          scopeId: scope?.id,
          payload: entity.payload,
        );
      }
    });
  }

  /// 返回指定远端 scope 当前存在的本地实体文档 ID，供 full-resync 把
  /// 远端多余实体转换成 tombstone。
  Future<Set<String>> getLocalDocumentIds({
    required SyncScopeType scopeType,
    required String scopeId,
    required String uid,
    String? householdId,
  }) async {
    final result = <String>{};
    for (final entity in await _readAllLocalEntities()) {
      final scope = await _resolveScope(
        entity.entityType,
        entity.payload,
        uid: uid,
        householdId: householdId,
      );
      if (scope?.type == scopeType && scope?.id == scopeId) {
        result.add(syncDocumentId(entity.entityType, entity.entityId));
      }
    }
    return result;
  }

  /// 为 full-resync 中本地已不存在、远端仍存在的实体补一条带远端 revision
  /// 基线的 tombstone。
  Future<void> enqueueRemoteTombstone({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String scopeId,
    required int baseRevision,
  }) async {
    final existing = await _findPendingMutation(
      entityType: entityType,
      entityId: entityId,
      scopeType: scopeType,
      scopeId: scopeId,
    );
    if (existing != null) {
      return;
    }
    final createdAt = DateTime.now().toUtc();
    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: _newId('sync', createdAt),
            entityType: entityType.name,
            entityId: entityId,
            operation: SyncOperation.delete.name,
            scopeType: scopeType.name,
            scopeId: Value(scopeId),
            baseRevision: Value(baseRevision),
            payloadJson: Value(
              jsonEncode({
                'id': entityId,
                'deletedAt': createdAt.toIso8601String(),
              }),
            ),
            createdAt: createdAt,
          ),
        );
  }

  /// 返回同一实体当前未确认的本地操作，供远端 snapshot 在应用前检测并发。
  Future<SyncOutboxItem?> getPendingFor({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String scopeId,
  }) async {
    final row = await _findPendingMutation(
      entityType: entityType,
      entityId: entityId,
      scopeType: scopeType,
      scopeId: scopeId,
    );
    return row == null ? null : _outboxFromRow(row);
  }

  /// 仅返回当前用户及 active household 可上传的队列，local 数据不会阻塞
  /// 已具备远端 scope 的操作。
  Future<List<SyncOutboxItem>> getPendingForScopes({
    required String uid,
    String? householdId,
    int limit = 100,
  }) async {
    final now = DateTime.now().toUtc();
    Expression<bool> scopeExpression =
        _db.syncOutbox.scopeType.equals(SyncScopeType.user.name) &
        _db.syncOutbox.scopeId.equals(uid);
    if (householdId != null) {
      scopeExpression =
          scopeExpression |
          (_db.syncOutbox.scopeType.equals(SyncScopeType.household.name) &
              _db.syncOutbox.scopeId.equals(householdId));
    }
    final conflicts = await getUnresolvedConflicts();
    final rows =
        await (_db.select(_db.syncOutbox)
              ..where(
                (table) =>
                    scopeExpression &
                    (table.nextAttemptAt.isNull() |
                        table.nextAttemptAt.isSmallerOrEqualValue(now)),
              )
              ..orderBy([(table) => OrderingTerm.asc(table.createdAt)])
              ..limit(limit + conflicts.length))
            .get();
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

  /// 读取本地附件原件。上传失败只影响 outbox 状态，不删除这里返回的字节。
  Future<SyncAttachmentData?> getAttachmentData(String attachmentId) async {
    final row = await (_db.select(
      _db.transactionAttachments,
    )..where((table) => table.id.equals(attachmentId))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return SyncAttachmentData(
      bytes: row.bytes,
      fileName: row.fileName,
      mimeType: row.mimeType,
    );
  }

  /// 读取单条冲突，供"使用远端版本"流程取得被保留的远端 payload。
  Future<SyncConflict?> getConflict(String conflictId) async {
    final row = await (_db.select(
      _db.syncConflicts,
    )..where((table) => table.id.equals(conflictId))).getSingleOrNull();
    return row == null ? null : _conflictFromRow(row);
  }

  /// 应用一条远端实体并在同一 Drift 事务内推进 revision。重复或旧
  /// revision 直接跳过，且远端门禁保证不会回写 outbox。
  Future<void> applyRemoteRecord({
    required SyncEntityType entityType,
    required String entityId,
    required SyncScopeType scopeType,
    required String scopeId,
    required int revision,
    required bool deleted,
    Map<String, Object?>? payload,
    DateTime? remoteUpdatedAt,
    Uint8List? attachmentBytes,
  }) async {
    if (revision <= 0) {
      throw ArgumentError.value(revision, 'revision', 'must be positive');
    }
    if (!deleted && payload == null) {
      throw ArgumentError.notNull('payload');
    }
    await runApplyingRemote(() {
      return _db.transaction(() async {
        final metadata = await getMetadata(
          entityType: entityType,
          entityId: entityId,
          scopeType: scopeType,
          scopeId: scopeId,
        );
        if (metadata != null && revision <= metadata.revision) {
          return;
        }
        if (deleted) {
          await _deleteRemoteEntity(entityType, entityId);
        } else {
          await _upsertRemoteEntity(
            entityType,
            entityId,
            payload!,
            scopeType: scopeType,
            scopeId: scopeId,
            attachmentBytes: attachmentBytes,
          );
        }
        await registerRemoteRevision(
          entityType: entityType,
          entityId: entityId,
          scopeType: scopeType,
          scopeId: scopeId,
          revision: revision,
          remoteUpdatedAt: remoteUpdatedAt,
        );
      });
    });
  }

  Future<({SyncScopeType type, String id})?> _resolveScope(
    SyncEntityType entityType,
    Map<String, Object?>? payload, {
    required String uid,
    String? householdId,
  }) async {
    switch (entityType) {
      case SyncEntityType.account:
        if (payload == null) return null;
        return _scopeForOwner(
          ownerType: _requiredString(payload, 'ownerType'),
          ownerId: _optionalString(payload, 'ownerUid'),
          uid: uid,
          householdId: householdId,
        );
      case SyncEntityType.transaction:
        return _scopeForTransactionPayload(
          payload,
          uid: uid,
          householdId: householdId,
        );
      case SyncEntityType.attachment:
        if (payload == null) return null;
        final transactionId = _optionalString(payload, 'transactionId');
        if (transactionId == null) return null;
        final transaction = await (_db.select(
          _db.transactionsTable,
        )..where((table) => table.id.equals(transactionId))).getSingleOrNull();
        if (transaction == null) {
          return _scopeForTransactionPayload(
            payload,
            uid: uid,
            householdId: householdId,
          );
        }
        return _scopeForTransactionPayload(
          _transactionPayload(transaction),
          uid: uid,
          householdId: householdId,
        );
      case SyncEntityType.balanceAdjustment:
        if (payload == null) return null;
        return _scopeForAccountId(
          _requiredString(payload, 'accountId'),
          uid: uid,
          householdId: householdId,
        );
      case SyncEntityType.category:
      case SyncEntityType.subcategory:
      case SyncEntityType.budget:
      case SyncEntityType.transactionTemplate:
      case SyncEntityType.cashFlowRule:
      case SyncEntityType.fullLedger:
        return (type: SyncScopeType.user, id: uid);
    }
  }

  Future<({SyncScopeType type, String id})?> _scopeForTransactionPayload(
    Map<String, Object?>? payload, {
    required String uid,
    String? householdId,
  }) async {
    if (payload == null) return null;
    final accountIds = <String>{
      if (_optionalString(payload, 'accountId') case final String id) id,
      if (_optionalString(payload, 'fromAccountId') case final String id) id,
      if (_optionalString(payload, 'toAccountId') case final String id) id,
    };
    if (accountIds.isEmpty) return null;
    ({SyncScopeType type, String id})? resolved;
    for (final accountId in accountIds) {
      final current = await _scopeForAccountId(
        accountId,
        uid: uid,
        householdId: householdId,
      );
      if (current == null) return null;
      if (resolved != null &&
          (resolved.type != current.type || resolved.id != current.id)) {
        throw StateError('Transaction accounts have different sync scopes');
      }
      resolved = current;
    }
    return resolved;
  }

  Future<({SyncScopeType type, String id})?> _scopeForAccountId(
    String accountId, {
    required String uid,
    String? householdId,
  }) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((table) => table.id.equals(accountId))).getSingleOrNull();
    if (account == null) return null;
    return _scopeForOwner(
      ownerType: account.ownerType,
      ownerId: account.ownerUid,
      uid: uid,
      householdId: householdId,
    );
  }

  ({SyncScopeType type, String id})? _scopeForOwner({
    required String ownerType,
    required String? ownerId,
    required String uid,
    String? householdId,
  }) {
    if (ownerType == 'shared') {
      final target = ownerId ?? householdId;
      return target == null || target.isEmpty
          ? null
          : (type: SyncScopeType.household, id: target);
    }
    if (ownerId != null && ownerId != uid) {
      return null;
    }
    return (type: SyncScopeType.user, id: uid);
  }

  Future<List<_LocalSyncEntity>> _readAllLocalEntities() async {
    final accounts = await _db.select(_db.accounts).get();
    final categories = await _db.select(_db.categoriesTable).get();
    final subcategories = await _db.select(_db.subcategories).get();
    final transactions = await _db.select(_db.transactionsTable).get();
    final attachments = await _db.select(_db.transactionAttachments).get();
    final budgets = await _db.select(_db.budgets).get();
    final adjustments = await _db.select(_db.balanceAdjustments).get();
    final templates = await _db.select(_db.transactionTemplates).get();
    final rules = await _db.select(_db.cashFlowRules).get();
    return [
      for (final row in accounts)
        _LocalSyncEntity(SyncEntityType.account, row.id, _accountPayload(row)),
      for (final row in categories)
        _LocalSyncEntity(
          SyncEntityType.category,
          row.id,
          _categoryPayload(row),
        ),
      for (final row in subcategories)
        _LocalSyncEntity(
          SyncEntityType.subcategory,
          row.id,
          _subcategoryPayload(row),
        ),
      for (final row in transactions)
        _LocalSyncEntity(
          SyncEntityType.transaction,
          row.id,
          _transactionPayload(row),
        ),
      for (final row in attachments)
        _LocalSyncEntity(
          SyncEntityType.attachment,
          row.id,
          _attachmentPayload(row),
        ),
      for (final row in budgets)
        _LocalSyncEntity(SyncEntityType.budget, row.id, _budgetPayload(row)),
      for (final row in adjustments)
        _LocalSyncEntity(
          SyncEntityType.balanceAdjustment,
          row.id,
          _adjustmentPayload(row),
        ),
      for (final row in templates)
        _LocalSyncEntity(
          SyncEntityType.transactionTemplate,
          row.id,
          _templatePayload(row),
        ),
      for (final row in rules)
        _LocalSyncEntity(
          SyncEntityType.cashFlowRule,
          row.id,
          _rulePayload(row),
        ),
    ];
  }

  Future<void> _upsertRemoteEntity(
    SyncEntityType entityType,
    String entityId,
    Map<String, Object?> payload, {
    required SyncScopeType scopeType,
    required String scopeId,
    Uint8List? attachmentBytes,
  }) async {
    switch (entityType) {
      case SyncEntityType.account:
        final isHousehold = scopeType == SyncScopeType.household;
        await _db
            .into(_db.accounts)
            .insertOnConflictUpdate(
              AccountsCompanion.insert(
                id: entityId,
                name: _requiredString(payload, 'name'),
                kind: _requiredString(payload, 'kind'),
                currencyCode: _requiredString(payload, 'currencyCode'),
                balance: _requiredNumber(payload, 'balance'),
                ownerType: isHousehold ? 'shared' : 'individual',
                ownerUid: Value(scopeId),
                archivedAt: Value(_optionalDate(payload, 'archivedAt')),
                createdAt: _requiredDate(payload, 'createdAt'),
              ),
            );
      case SyncEntityType.category:
        await _db
            .into(_db.categoriesTable)
            .insertOnConflictUpdate(
              CategoriesTableCompanion.insert(
                id: entityId,
                name: _requiredString(payload, 'name'),
                sortOrder: _requiredInt(payload, 'sortOrder'),
              ),
            );
      case SyncEntityType.subcategory:
        await _db
            .into(_db.subcategories)
            .insertOnConflictUpdate(
              SubcategoriesCompanion.insert(
                id: entityId,
                categoryId: _requiredString(payload, 'categoryId'),
                name: _requiredString(payload, 'name'),
                sortOrder: _requiredInt(payload, 'sortOrder'),
              ),
            );
      case SyncEntityType.transaction:
        await _validateRemoteAccountReferences(
          payload,
          scopeType: scopeType,
          scopeId: scopeId,
        );
        await _db
            .into(_db.transactionsTable)
            .insertOnConflictUpdate(
              TransactionsTableCompanion.insert(
                id: entityId,
                type: _requiredString(payload, 'type'),
                status: Value(_requiredString(payload, 'status')),
                amount: _requiredNumber(payload, 'amount'),
                currencyCode: _requiredString(payload, 'currencyCode'),
                categoryId: Value(_optionalString(payload, 'categoryId')),
                accountId: Value(_optionalString(payload, 'accountId')),
                fromAccountId: Value(_optionalString(payload, 'fromAccountId')),
                toAccountId: Value(_optionalString(payload, 'toAccountId')),
                merchant: Value(_optionalString(payload, 'merchant')),
                note: Value(_optionalString(payload, 'note')),
                occurredAt: _requiredDate(payload, 'occurredAt'),
                importBatchId: Value(_optionalString(payload, 'importBatchId')),
                createdAt: _requiredDate(payload, 'createdAt'),
              ),
            );
      case SyncEntityType.attachment:
        if (attachmentBytes == null) {
          throw StateError(
            'Remote attachment bytes are unavailable: $entityId',
          );
        }
        if (attachmentBytes.length > 20 * 1024 * 1024) {
          throw StateError('Remote attachment exceeds local size limit');
        }
        await _db
            .into(_db.transactionAttachments)
            .insertOnConflictUpdate(
              TransactionAttachmentsCompanion.insert(
                id: entityId,
                transactionId: _requiredString(payload, 'transactionId'),
                fileName: _requiredString(payload, 'fileName'),
                mimeType: _requiredString(payload, 'mimeType'),
                bytes: attachmentBytes,
                ocrCandidateJson: Value(
                  _optionalString(payload, 'ocrCandidateJson'),
                ),
                createdAt: _requiredDate(payload, 'createdAt'),
              ),
            );
      case SyncEntityType.budget:
        final sameCategory =
            await (_db.select(_db.budgets)..where(
                  (table) => table.categoryId.equals(
                    _requiredString(payload, 'categoryId'),
                  ),
                ))
                .getSingleOrNull();
        if (sameCategory != null && sameCategory.id != entityId) {
          throw StateError(
            'Remote budget conflicts with local category budget',
          );
        }
        await _db
            .into(_db.budgets)
            .insertOnConflictUpdate(
              BudgetsCompanion.insert(
                id: entityId,
                categoryId: _requiredString(payload, 'categoryId'),
                amountLimit: _requiredNumber(payload, 'amountLimit'),
                currencyCode: Value(_requiredString(payload, 'currencyCode')),
                createdAt: _requiredDate(payload, 'createdAt'),
              ),
            );
      case SyncEntityType.balanceAdjustment:
        await _validateRemoteAccountReferences(
          payload,
          scopeType: scopeType,
          scopeId: scopeId,
        );
        await _db
            .into(_db.balanceAdjustments)
            .insertOnConflictUpdate(
              BalanceAdjustmentsCompanion.insert(
                id: entityId,
                accountId: _requiredString(payload, 'accountId'),
                previousBalance: _requiredNumber(payload, 'previousBalance'),
                newBalance: _requiredNumber(payload, 'newBalance'),
                deltaAmount: _requiredNumber(payload, 'deltaAmount'),
                currencyCode: Value(_requiredString(payload, 'currencyCode')),
                operatorLabel: _requiredString(payload, 'operatorLabel'),
                operatorUid: Value(_optionalString(payload, 'operatorUid')),
                note: Value(_optionalString(payload, 'note')),
                adjustedAt: _requiredDate(payload, 'adjustedAt'),
              ),
            );
      case SyncEntityType.transactionTemplate:
        await _db
            .into(_db.transactionTemplates)
            .insertOnConflictUpdate(
              TransactionTemplatesCompanion.insert(
                id: entityId,
                name: _requiredString(payload, 'name'),
                transactionType: _requiredString(payload, 'transactionType'),
                amount: _requiredNumber(payload, 'amount'),
                currencyCode: _requiredString(payload, 'currencyCode'),
                categoryId: Value(_optionalString(payload, 'categoryId')),
                accountId: Value(_optionalString(payload, 'accountId')),
                fromAccountId: Value(_optionalString(payload, 'fromAccountId')),
                toAccountId: Value(_optionalString(payload, 'toAccountId')),
                merchant: Value(_optionalString(payload, 'merchant')),
                note: Value(_optionalString(payload, 'note')),
                isActive: Value(_requiredBool(payload, 'isActive')),
                createdAt: _requiredDate(payload, 'createdAt'),
                updatedAt: _requiredDate(payload, 'updatedAt'),
              ),
            );
      case SyncEntityType.cashFlowRule:
        await _db
            .into(_db.cashFlowRules)
            .insertOnConflictUpdate(
              CashFlowRulesCompanion.insert(
                id: entityId,
                name: _requiredString(payload, 'name'),
                transactionType: _requiredString(payload, 'transactionType'),
                amount: _requiredNumber(payload, 'amount'),
                currencyCode: _requiredString(payload, 'currencyCode'),
                accountId: _requiredString(payload, 'accountId'),
                categoryId: _requiredString(payload, 'categoryId'),
                merchant: Value(_optionalString(payload, 'merchant')),
                note: Value(_optionalString(payload, 'note')),
                frequency: _requiredString(payload, 'frequency'),
                startDate: _requiredDate(payload, 'startDate'),
                isActive: Value(_requiredBool(payload, 'isActive')),
                createdAt: _requiredDate(payload, 'createdAt'),
                updatedAt: _requiredDate(payload, 'updatedAt'),
              ),
            );
      case SyncEntityType.fullLedger:
        throw StateError('fullLedger is not a remote business entity');
    }
  }

  Future<void> _validateRemoteAccountReferences(
    Map<String, Object?> payload, {
    required SyncScopeType scopeType,
    required String scopeId,
  }) async {
    final accountIds = <String>{
      if (_optionalString(payload, 'accountId') case final String id) id,
      if (_optionalString(payload, 'fromAccountId') case final String id) id,
      if (_optionalString(payload, 'toAccountId') case final String id) id,
    };
    for (final accountId in accountIds) {
      final account = await (_db.select(
        _db.accounts,
      )..where((table) => table.id.equals(accountId))).getSingleOrNull();
      if (account == null) {
        throw StateError('Remote record references a missing account');
      }
      final expectedOwnerType = scopeType == SyncScopeType.household
          ? 'shared'
          : 'individual';
      if (account.ownerType != expectedOwnerType ||
          account.ownerUid != scopeId) {
        throw StateError('Remote record crosses its account visibility scope');
      }
    }
  }

  Future<void> _deleteRemoteEntity(
    SyncEntityType entityType,
    String entityId,
  ) async {
    switch (entityType) {
      case SyncEntityType.account:
        await (_db.update(
          _db.accounts,
        )..where((table) => table.id.equals(entityId))).write(
          AccountsCompanion(archivedAt: Value(DateTime.now().toUtc())),
        );
      case SyncEntityType.category:
        await (_db.delete(
          _db.subcategories,
        )..where((table) => table.categoryId.equals(entityId))).go();
        await (_db.delete(
          _db.categoriesTable,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.subcategory:
        await (_db.delete(
          _db.subcategories,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.transaction:
        await (_db.delete(
          _db.transactionAttachments,
        )..where((table) => table.transactionId.equals(entityId))).go();
        await (_db.delete(
          _db.transactionsTable,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.attachment:
        await (_db.delete(
          _db.transactionAttachments,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.budget:
        await (_db.delete(
          _db.budgets,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.balanceAdjustment:
        await (_db.delete(
          _db.balanceAdjustments,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.transactionTemplate:
        await (_db.delete(
          _db.transactionTemplates,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.cashFlowRule:
        await (_db.delete(
          _db.cashFlowRules,
        )..where((table) => table.id.equals(entityId))).go();
      case SyncEntityType.fullLedger:
        throw StateError('fullLedger is not a remote business entity');
    }
  }
}
