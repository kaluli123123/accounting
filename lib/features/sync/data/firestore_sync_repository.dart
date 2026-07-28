import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/firebase/firebase_runtime.dart';
import '../domain/sync_models.dart';
import '../domain/sync_repository.dart';
import '../domain/sync_revision_protocol.dart';
import 'local_sync_store.dart';

/// Firestore/Storage 双向镜像。Drift 始终是本地事实源；网络、Firebase 配置
/// 或远端写入失败只改变同步状态，不阻断本地业务事务。
class FirestoreSyncRepository implements SyncRepository {
  FirestoreSyncRepository(
    this._local, {
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _injectedFirestore = firestore,
       _injectedStorage = storage {
    _localSubscription = _local.watchLocalSummary().listen((summary) {
      _localSummary = summary;
      _publish();
    });
  }

  final LocalSyncStore _local;
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseStorage? _injectedStorage;
  final StreamController<SyncSummary> _summaryController =
      StreamController<SyncSummary>.broadcast(sync: true);
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _remoteSubscriptions = {};

  late final StreamSubscription<SyncSummary> _localSubscription;
  SyncSummary _localSummary = const SyncSummary(
    status: SyncStatus.idle,
    pendingCount: 0,
    conflictCount: 0,
  );
  SyncStatus? _remoteStatus;
  String? _remoteError;
  String? _activeUid;
  String? _activeHouseholdId;
  Future<void>? _synchronizing;
  Future<void> _listenerPull = Future<void>.value();

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => _injectedStorage ?? FirebaseStorage.instance;

  @override
  Stream<SyncSummary> watchSummary() async* {
    yield _currentSummary();
    yield* _summaryController.stream;
  }

  @override
  Future<List<SyncConflict>> getConflicts() {
    return _local.getUnresolvedConflicts();
  }

  /// 认领本地队列、展开完整恢复、按顺序上传，再拉取远端增量。并发调用共享
  /// 同一个 Future，避免同一 outbox 被两个上传循环同时处理。
  @override
  Future<void> synchronize({required String uid, String? householdId}) {
    final active = _synchronizing;
    if (active != null) {
      return active;
    }
    final future = _synchronize(uid: uid, householdId: householdId);
    _synchronizing = future;
    return future.whenComplete(() {
      if (identical(_synchronizing, future)) {
        _synchronizing = null;
      }
    });
  }

  Future<void> _synchronize({required String uid, String? householdId}) async {
    if (!FirebaseRuntime.isAvailable) {
      _setRemoteStatus(SyncStatus.unavailable);
      throw const SyncUnavailableException();
    }
    if (uid.isEmpty) {
      throw ArgumentError.value(uid, 'uid', 'must not be empty');
    }
    _activeUid = uid;
    _activeHouseholdId = householdId;
    _setRemoteStatus(SyncStatus.syncing);
    try {
      await _local.claimLocalOutbox(uid, householdId: householdId);
      final didExpand = await _expandFullResyncMarkers(
        uid: uid,
        householdId: householdId,
      );
      if (didExpand) {
        await _queueFullResyncTombstones(uid: uid, householdId: householdId);
      }
      await _uploadPending(uid: uid, householdId: householdId);
      await _pullScope(SyncScopeType.user, uid);
      if (householdId != null) {
        await _pullScope(SyncScopeType.household, householdId);
      }
      await _ensureRemoteListeners(uid, householdId);
      _setRemoteStatus(null);
    } on FirebaseException catch (error) {
      _setRemoteStatus(
        _isOffline(error) ? SyncStatus.offline : SyncStatus.error,
        error: error.message ?? error.code,
      );
      rethrow;
    } catch (error) {
      if (error is! SyncUnavailableException) {
        _setRemoteStatus(SyncStatus.error, error: error.toString());
      }
      rethrow;
    }
  }

  Future<bool> _expandFullResyncMarkers({
    required String uid,
    String? householdId,
  }) async {
    var expanded = false;
    while (true) {
      final pending = await _local.getPendingForScopes(
        uid: uid,
        householdId: householdId,
      );
      final marker = pending
          .where((item) => item.operation == SyncOperation.fullResync)
          .firstOrNull;
      if (marker == null) {
        return expanded;
      }
      await _local.expandFullResync(marker, uid: uid, householdId: householdId);
      await _local.claimLocalOutbox(uid, householdId: householdId);
      expanded = true;
    }
  }

  Future<void> _queueFullResyncTombstones({
    required String uid,
    String? householdId,
  }) async {
    await _queueMissingRemoteEntities(
      scopeType: SyncScopeType.user,
      scopeId: uid,
      uid: uid,
      householdId: householdId,
    );
    if (householdId != null) {
      await _queueMissingRemoteEntities(
        scopeType: SyncScopeType.household,
        scopeId: householdId,
        uid: uid,
        householdId: householdId,
      );
    }
  }

  Future<void> _queueMissingRemoteEntities({
    required SyncScopeType scopeType,
    required String scopeId,
    required String uid,
    String? householdId,
  }) async {
    final localIds = await _local.getLocalDocumentIds(
      scopeType: scopeType,
      scopeId: scopeId,
      uid: uid,
      householdId: householdId,
    );
    final remote = await _entityCollection(scopeType, scopeId).get();
    for (final document in remote.docs) {
      final record = _remoteRecord(
        document.data(),
        scopeType: scopeType,
        scopeId: scopeId,
      );
      if (record.deleted || localIds.contains(document.id)) {
        continue;
      }
      await _local.enqueueRemoteTombstone(
        entityType: record.entityType,
        entityId: record.entityId,
        scopeType: scopeType,
        scopeId: scopeId,
        baseRevision: record.revision,
      );
    }
  }

  Future<void> _uploadPending({
    required String uid,
    String? householdId,
  }) async {
    while (true) {
      final items = await _local.getPendingForScopes(
        uid: uid,
        householdId: householdId,
      );
      final uploadable = items
          .where((item) => item.operation != SyncOperation.fullResync)
          .toList(growable: false);
      if (uploadable.isEmpty) {
        return;
      }
      for (final item in uploadable) {
        try {
          await _uploadOne(item, uid: uid);
        } on _RevisionConflict catch (conflict) {
          await _local.createConflict(
            localItem: item,
            remoteRevision: conflict.remoteRevision,
            remotePayload: conflict.remotePayload,
          );
        } catch (error) {
          await _local.markFailed(item.id, error);
          rethrow;
        }
      }
    }
  }

  Future<void> _uploadOne(SyncOutboxItem item, {required String uid}) async {
    final scopeId = item.scopeId;
    if (scopeId == null || item.scopeType == SyncScopeType.local) {
      throw StateError('Outbox item has no remote scope: ${item.id}');
    }
    final document = _entityCollection(
      item.scopeType,
      scopeId,
    ).doc(syncDocumentId(item.entityType, item.entityId));
    final payload = _decodeOutboxPayload(item.payloadJson);
    if (item.entityType == SyncEntityType.account &&
        item.operation == SyncOperation.upsert &&
        payload != null) {
      payload['ownerType'] = item.scopeType == SyncScopeType.household
          ? 'shared'
          : 'individual';
      payload['ownerUid'] = scopeId;
    }
    String? uploadedStoragePath;
    if (item.entityType == SyncEntityType.attachment &&
        item.operation == SyncOperation.upsert) {
      final attachment = await _local.getAttachmentData(item.entityId);
      if (attachment == null) {
        throw StateError('Local attachment is unavailable: ${item.entityId}');
      }
      final transactionId = _optionalMapString(payload, 'transactionId');
      if (transactionId == null) {
        throw const FormatException('Attachment has no transaction reference');
      }
      uploadedStoragePath = _storagePath(item);
      await _storage
          .ref(uploadedStoragePath)
          .putData(
            attachment.bytes,
            SettableMetadata(
              contentType: attachment.mimeType,
              customMetadata: {
                'scopeType': item.scopeType.name,
                'scopeId': scopeId,
                'attachmentId': item.entityId,
                'mutationId': item.id,
                'transactionId': transactionId,
              },
            ),
          );
      payload!['storagePath'] = uploadedStoragePath;
    }

    final fingerprint = syncMutationFingerprint(item.operation, payload);
    final result = await _firestore.runTransaction<_CommitResult>((
      transaction,
    ) async {
      final snapshot = await transaction.get(document);
      final remote = snapshot.data();
      final remoteRevision = _remoteRevision(remote);
      final currentStoragePath = _remoteStoragePath(remote);
      final decision = decideSyncRevision(
        baseRevision: item.baseRevision,
        remoteRevision: remoteRevision,
        mutationId: item.id,
        mutationFingerprint: fingerprint,
        remoteMutationId: remote?['lastMutationId'] as String?,
        remoteMutationFingerprint: remote?['mutationFingerprint'] as String?,
      );
      switch (decision.action) {
        case SyncRevisionAction.alreadyApplied:
          return _CommitResult(
            revision: decision.revision,
            cleanupStoragePath: _remoteCleanupStoragePath(remote),
            alreadyApplied: true,
          );
        case SyncRevisionAction.rebase:
          return _CommitResult(
            revision: decision.revision,
            cleanupStoragePath: _remoteCleanupStoragePath(remote),
            alreadyApplied: true,
            fingerprintMatches: false,
          );
        case SyncRevisionAction.conflict:
          return _CommitResult.conflict(
            remoteRevision: decision.revision,
            remotePayload: _remotePayload(remote),
            cleanupStoragePath: currentStoragePath,
          );
        case SyncRevisionAction.commit:
          break;
      }
      final newRevision = decision.revision;
      final remoteDocument = <String, Object?>{
        'entityType': item.entityType.name,
        'entityId': item.entityId,
        'revision': newRevision,
        'deleted': item.operation == SyncOperation.delete,
        'payload': item.operation == SyncOperation.delete ? null : payload,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
        'lastMutationId': item.id,
        'mutationFingerprint': fingerprint,
      };
      if (item.entityType == SyncEntityType.attachment) {
        remoteDocument['storagePath'] =
            uploadedStoragePath ?? currentStoragePath;
        remoteDocument['cleanupStoragePath'] =
            currentStoragePath != uploadedStoragePath
            ? currentStoragePath
            : null;
      }
      transaction.set(document, remoteDocument);
      return _CommitResult(
        revision: newRevision,
        cleanupStoragePath: currentStoragePath != uploadedStoragePath
            ? currentStoragePath
            : null,
      );
    });

    if (result.isConflict) {
      if (uploadedStoragePath != null) {
        await _deleteStorageIfPresent(uploadedStoragePath);
      }
      throw _RevisionConflict(
        remoteRevision: result.revision,
        remotePayload: result.remotePayload,
      );
    }
    if (result.alreadyApplied && !result.fingerprintMatches) {
      await _local.rebaseOutboxAfterRemoteCommit(
        item: item,
        remoteRevision: result.revision,
      );
      return;
    }
    if (item.entityType == SyncEntityType.attachment) {
      final oldPath = result.cleanupStoragePath;
      if (oldPath != null && oldPath != uploadedStoragePath) {
        await _deleteStorageIfPresent(oldPath);
      }
    }
    await _local.confirmUploaded(
      item: item,
      newRevision: result.revision,
      remoteUpdatedAt: DateTime.now().toUtc(),
    );
  }

  Future<void> _pullScope(SyncScopeType scopeType, String scopeId) async {
    final snapshot = await _entityCollection(scopeType, scopeId).get();
    final records = [
      for (final document in snapshot.docs)
        _remoteRecord(document.data(), scopeType: scopeType, scopeId: scopeId),
    ]..sort(_remoteApplyOrder);
    for (final record in records) {
      await _applyRemoteRecord(record);
    }
  }

  Future<void> _applyRemoteRecord(_RemoteRecord record) async {
    final metadata = await _local.getMetadata(
      entityType: record.entityType,
      entityId: record.entityId,
      scopeType: record.scopeType,
      scopeId: record.scopeId,
    );
    if (metadata != null && record.revision <= metadata.revision) {
      return;
    }
    final pending = await _local.getPendingFor(
      entityType: record.entityType,
      entityId: record.entityId,
      scopeType: record.scopeType,
      scopeId: record.scopeId,
    );
    if (pending != null) {
      if (record.revision <= pending.baseRevision) {
        return;
      }
      if (record.lastMutationId == pending.id) {
        final fingerprint = syncMutationFingerprint(
          pending.operation,
          _decodeOutboxPayload(pending.payloadJson),
        );
        if (fingerprint == record.mutationFingerprint) {
          await _local.confirmUploaded(
            item: pending,
            newRevision: record.revision,
            remoteUpdatedAt: record.updatedAt,
          );
        } else {
          await _local.rebaseOutboxAfterRemoteCommit(
            item: pending,
            remoteRevision: record.revision,
          );
        }
        return;
      }
      await _local.createConflict(
        localItem: pending,
        remoteRevision: record.revision,
        remotePayload: record.deleted ? null : record.payload,
      );
      return;
    }
    Uint8List? attachmentBytes;
    if (record.entityType == SyncEntityType.attachment && !record.deleted) {
      final storagePath = _optionalMapString(record.payload, 'storagePath');
      if (storagePath == null) {
        throw const FormatException('Remote attachment has no Storage pointer');
      }
      attachmentBytes = await _storage
          .ref(storagePath)
          .getData(20 * 1024 * 1024);
      if (attachmentBytes == null) {
        throw StateError('Remote attachment download returned no data');
      }
    }
    await _local.applyRemoteRecord(
      entityType: record.entityType,
      entityId: record.entityId,
      scopeType: record.scopeType,
      scopeId: record.scopeId,
      revision: record.revision,
      deleted: record.deleted,
      payload: record.payload,
      remoteUpdatedAt: record.updatedAt,
      attachmentBytes: attachmentBytes,
    );
  }

  Future<void> _ensureRemoteListeners(String uid, String? householdId) async {
    final expected = <String, ({SyncScopeType type, String id})>{
      'user:$uid': (type: SyncScopeType.user, id: uid),
      if (householdId != null)
        'household:$householdId': (
          type: SyncScopeType.household,
          id: householdId,
        ),
    };
    final obsolete = _remoteSubscriptions.keys
        .where((key) => !expected.containsKey(key))
        .toList();
    for (final key in obsolete) {
      await _remoteSubscriptions.remove(key)?.cancel();
    }
    for (final entry in expected.entries) {
      if (_remoteSubscriptions.containsKey(entry.key)) {
        continue;
      }
      final scope = entry.value;
      _remoteSubscriptions[entry.key] = _entityCollection(scope.type, scope.id)
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              final records = <_RemoteRecord>[];
              for (final change in snapshot.docChanges) {
                if (change.doc.metadata.hasPendingWrites) {
                  continue;
                }
                final data = change.doc.data();
                if (data == null) {
                  continue;
                }
                records.add(
                  _remoteRecord(data, scopeType: scope.type, scopeId: scope.id),
                );
              }
              records.sort(_remoteApplyOrder);
              if (records.isEmpty) {
                return;
              }
              _listenerPull = _listenerPull
                  .then((_) async {
                    for (final record in records) {
                      await _applyRemoteRecord(record);
                    }
                  })
                  .catchError((Object error) {
                    final status =
                        error is FirebaseException && _isOffline(error)
                        ? SyncStatus.offline
                        : SyncStatus.error;
                    _setRemoteStatus(status, error: error.toString());
                  });
            },
            onError: (Object error) {
              final status = error is FirebaseException && _isOffline(error)
                  ? SyncStatus.offline
                  : SyncStatus.error;
              _setRemoteStatus(status, error: error.toString());
            },
          );
    }
  }

  @override
  Future<void> resolveConflict(
    String conflictId,
    SyncConflictResolution resolution,
  ) async {
    final conflict = await _local.getConflict(conflictId);
    if (conflict == null || conflict.resolution != null) {
      throw StateError('Sync conflict does not exist: $conflictId');
    }
    if (resolution == SyncConflictResolution.useRemote) {
      final payload = _decodeOutboxPayload(conflict.remotePayloadJson);
      Uint8List? attachmentBytes;
      if (conflict.entityType == SyncEntityType.attachment && payload != null) {
        final storagePath = _optionalMapString(payload, 'storagePath');
        if (storagePath == null) {
          throw const FormatException(
            'Remote attachment has no Storage pointer',
          );
        }
        attachmentBytes = await _storage
            .ref(storagePath)
            .getData(20 * 1024 * 1024);
      }
      await _local.applyRemoteRecord(
        entityType: conflict.entityType,
        entityId: conflict.entityId,
        scopeType: conflict.scopeType,
        scopeId: conflict.scopeId!,
        revision: conflict.remoteRevision,
        deleted: payload == null,
        payload: payload,
        attachmentBytes: attachmentBytes,
      );
    }
    await _local.resolveConflict(conflictId, resolution);
    final uid = _activeUid;
    if (uid != null) {
      await synchronize(uid: uid, householdId: _activeHouseholdId);
    }
  }

  @override
  Future<void> retryFailed() async {
    await _local.retryFailedNow();
    final uid = _activeUid;
    if (uid != null) {
      await synchronize(uid: uid, householdId: _activeHouseholdId);
    }
  }

  /// 释放本地与远端监听；应用级 singleton 正常运行期间不会调用，仅供进程
  /// 关闭或隔离诊断环境显式清理资源。
  Future<void> close() async {
    await _localSubscription.cancel();
    for (final subscription in _remoteSubscriptions.values) {
      await subscription.cancel();
    }
    _remoteSubscriptions.clear();
    await _summaryController.close();
  }

  CollectionReference<Map<String, dynamic>> _entityCollection(
    SyncScopeType scopeType,
    String scopeId,
  ) {
    return switch (scopeType) {
      SyncScopeType.user =>
        _firestore.collection('users').doc(scopeId).collection('entities'),
      SyncScopeType.household =>
        _firestore.collection('households').doc(scopeId).collection('entities'),
      SyncScopeType.local => throw ArgumentError(
        'Local scope has no Firestore collection',
      ),
    };
  }

  String _storagePath(SyncOutboxItem item) {
    final scopeId = item.scopeId!;
    final root = item.scopeType == SyncScopeType.household
        ? 'households'
        : 'users';
    return '$root/$scopeId/attachments/${item.entityId}/${item.id}';
  }

  Future<void> _deleteStorageIfPresent(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  void _setRemoteStatus(SyncStatus? status, {String? error}) {
    _remoteStatus = status;
    _remoteError = error;
    _publish();
  }

  void _publish() {
    if (!_summaryController.isClosed) {
      _summaryController.add(_currentSummary());
    }
  }

  SyncSummary _currentSummary() {
    final status =
        _remoteStatus ??
        (_localSummary.conflictCount > 0
            ? SyncStatus.conflict
            : _localSummary.status);
    return SyncSummary(
      status: FirebaseRuntime.isAvailable ? status : SyncStatus.unavailable,
      pendingCount: _localSummary.pendingCount,
      conflictCount: _localSummary.conflictCount,
      lastSyncedAt: _localSummary.lastSyncedAt,
      lastError: _remoteError ?? _localSummary.lastError,
    );
  }

  bool _isOffline(FirebaseException error) {
    return error.code == 'unavailable' ||
        error.code == 'network-request-failed' ||
        error.code == 'deadline-exceeded';
  }
}

final class _RemoteRecord {
  const _RemoteRecord({
    required this.entityType,
    required this.entityId,
    required this.scopeType,
    required this.scopeId,
    required this.revision,
    required this.deleted,
    required this.payload,
    this.updatedAt,
    this.lastMutationId,
    this.mutationFingerprint,
  });

  final SyncEntityType entityType;
  final String entityId;
  final SyncScopeType scopeType;
  final String scopeId;
  final int revision;
  final bool deleted;
  final Map<String, Object?>? payload;
  final DateTime? updatedAt;
  final String? lastMutationId;
  final String? mutationFingerprint;
}

final class _CommitResult {
  const _CommitResult({
    required this.revision,
    this.cleanupStoragePath,
    this.alreadyApplied = false,
    this.fingerprintMatches = true,
    this.isConflict = false,
    this.remotePayload,
  });

  factory _CommitResult.conflict({
    required int remoteRevision,
    required Map<String, Object?>? remotePayload,
    String? cleanupStoragePath,
  }) {
    return _CommitResult(
      revision: remoteRevision,
      cleanupStoragePath: cleanupStoragePath,
      isConflict: true,
      remotePayload: remotePayload,
    );
  }

  final int revision;
  final String? cleanupStoragePath;
  final bool alreadyApplied;
  final bool fingerprintMatches;
  final bool isConflict;
  final Map<String, Object?>? remotePayload;
}

final class _RevisionConflict implements Exception {
  const _RevisionConflict({
    required this.remoteRevision,
    required this.remotePayload,
  });

  final int remoteRevision;
  final Map<String, Object?>? remotePayload;
}

_RemoteRecord _remoteRecord(
  Map<String, dynamic> data, {
  required SyncScopeType scopeType,
  required String scopeId,
}) {
  final entityType = data['entityType'];
  final entityId = data['entityId'];
  final revision = data['revision'];
  final deleted = data['deleted'];
  if (entityType is! String ||
      entityId is! String ||
      revision is! int ||
      revision <= 0 ||
      deleted is! bool) {
    throw const FormatException('Invalid remote sync document');
  }
  final rawPayload = data['payload'];
  final payload = rawPayload == null
      ? null
      : Map<String, Object?>.from(rawPayload as Map);
  if (!deleted && payload == null) {
    throw const FormatException('Remote upsert has no payload');
  }
  return _RemoteRecord(
    entityType: SyncEntityType.values.byName(entityType),
    entityId: entityId,
    scopeType: scopeType,
    scopeId: scopeId,
    revision: revision,
    deleted: deleted,
    payload: payload,
    updatedAt: switch (data['updatedAt']) {
      final Timestamp timestamp => timestamp.toDate(),
      _ => null,
    },
    lastMutationId: data['lastMutationId'] as String?,
    mutationFingerprint: data['mutationFingerprint'] as String?,
  );
}

Map<String, Object?>? _decodeOutboxPayload(String? payloadJson) {
  if (payloadJson == null) return null;
  final decoded = jsonDecode(payloadJson);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Sync payload must be an object');
  }
  return decoded;
}

int _remoteRevision(Map<String, dynamic>? remote) {
  if (remote == null) return 0;
  final value = remote['revision'];
  if (value is! int || value < 0) {
    throw const FormatException('Remote revision must be a non-negative int');
  }
  return value;
}

Map<String, Object?>? _remotePayload(Map<String, dynamic>? remote) {
  final payload = remote?['payload'];
  return payload == null ? null : Map<String, Object?>.from(payload as Map);
}

String? _remoteStoragePath(Map<String, dynamic>? remote) {
  final topLevel = remote?['storagePath'];
  return topLevel is String
      ? topLevel
      : _optionalMapString(_remotePayload(remote), 'storagePath');
}

String? _remoteCleanupStoragePath(Map<String, dynamic>? remote) {
  final value = remote?['cleanupStoragePath'];
  return value is String ? value : null;
}

String? _optionalMapString(Map<String, Object?>? map, String key) {
  final value = map?[key];
  return value is String ? value : null;
}

int _remoteApplyOrder(_RemoteRecord left, _RemoteRecord right) {
  int rank(_RemoteRecord record) {
    const upsertOrder = {
      SyncEntityType.account: 0,
      SyncEntityType.category: 1,
      SyncEntityType.subcategory: 2,
      SyncEntityType.budget: 3,
      SyncEntityType.transactionTemplate: 4,
      SyncEntityType.cashFlowRule: 5,
      SyncEntityType.transaction: 6,
      SyncEntityType.balanceAdjustment: 7,
      SyncEntityType.attachment: 8,
      SyncEntityType.fullLedger: 9,
    };
    const deleteOrder = {
      SyncEntityType.attachment: 0,
      SyncEntityType.balanceAdjustment: 1,
      SyncEntityType.transaction: 2,
      SyncEntityType.budget: 3,
      SyncEntityType.transactionTemplate: 4,
      SyncEntityType.cashFlowRule: 5,
      SyncEntityType.subcategory: 6,
      SyncEntityType.category: 7,
      SyncEntityType.account: 8,
      SyncEntityType.fullLedger: 9,
    };
    return (record.deleted ? deleteOrder : upsertOrder)[record.entityType]!;
  }

  return rank(left).compareTo(rank(right));
}
