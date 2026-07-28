import 'sync_models.dart';

/// Firebase 尚未配置时同步明确不可用，本地记账能力不受影响。
class SyncUnavailableException implements Exception {
  const SyncUnavailableException();
}

/// data 层业务仓库在其现有 Drift 事务内调用，用同一原子边界记录同步变更。
abstract interface class SyncMutationRecorder {
  bool get isApplyingRemote;

  Future<void> enqueueMutation({
    required SyncEntityType entityType,
    required String entityId,
    required SyncOperation operation,
    required SyncScopeType scopeType,
    String? scopeId,
    Map<String, Object?>? payload,
  });
}

/// P1 云同步对 application 层暴露的抽象接口，不泄漏 Firebase SDK 类型。
abstract interface class SyncRepository {
  Stream<SyncSummary> watchSummary();

  Future<List<SyncConflict>> getConflicts();

  Future<void> synchronize({required String uid, String? householdId});

  Future<void> resolveConflict(
    String conflictId,
    SyncConflictResolution resolution,
  );

  Future<void> retryFailed();
}
