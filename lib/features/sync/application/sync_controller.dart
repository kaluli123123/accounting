import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../../auth/application/auth_controller.dart';
import '../../households/application/household_controller.dart';
import '../domain/sync_models.dart';
import '../domain/sync_repository.dart';

part 'sync_controller.g.dart';

/// 监听身份变化并触发同步；所有网络与冲突规则仍由 [SyncRepository] 实现。
@Riverpod(keepAlive: true)
class SyncController extends _$SyncController {
  SyncRepository get _repository => getIt<SyncRepository>();
  Future<void> _syncQueue = Future<void>.value();

  @override
  Stream<SyncSummary> build() {
    final hasCloudIdentity =
        ref.watch(authControllerProvider).value?.uid != null;
    ref.listen(authControllerProvider, (previous, next) {
      next.whenData((session) => _queueSynchronization());
    });
    ref.listen(householdControllerProvider, (previous, next) {
      next.whenData((household) => _queueSynchronization());
    });
    ref.read(authControllerProvider).whenData((session) {
      _queueSynchronization();
    });
    return _repository.watchSummary().map((summary) {
      if (hasCloudIdentity || summary.status == SyncStatus.unavailable) {
        return summary;
      }
      return SyncSummary(
        status: SyncStatus.localOnly,
        pendingCount: summary.pendingCount,
        conflictCount: summary.conflictCount,
        lastSyncedAt: summary.lastSyncedAt,
        lastError: summary.lastError,
      );
    });
  }

  /// 用户主动要求立即同步；纯本地访客没有 UID 时返回明确不可用错误。
  Future<void> synchronizeNow() async {
    final session = await ref.read(authControllerProvider.future);
    final uid = session?.uid;
    if (uid == null) {
      throw const SyncUnavailableException();
    }
    final householdId = ref
        .read(householdControllerProvider)
        .value
        ?.household
        .id;
    await _repository.synchronize(uid: uid, householdId: householdId);
  }

  /// 按用户选择解决冲突，Repository 会保留选择记录并在需要时重新入队。
  Future<void> resolveConflict(
    String conflictId,
    SyncConflictResolution resolution,
  ) {
    return _repository.resolveConflict(conflictId, resolution);
  }

  /// 清除失败项的退避时间并立即重试。
  Future<void> retryFailed() => _repository.retryFailed();

  /// 返回尚未解决的冲突快照，状态变化后由页面重新读取。
  Future<List<SyncConflict>> loadConflicts() => _repository.getConflicts();

  void _queueSynchronization() {
    final uid = ref.read(authControllerProvider).value?.uid;
    if (uid == null) {
      return;
    }
    final householdId = ref
        .read(householdControllerProvider)
        .value
        ?.household
        .id;
    _syncQueue = _syncQueue
        .then(
          (_) => _repository.synchronize(uid: uid, householdId: householdId),
        )
        .catchError((Object _) {
          // Repository 已把真实错误映射到 SyncSummary，自动同步不再向 Zone 抛出。
        });
  }
}
