import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/balance_adjustment.dart';

part 'account_providers.g.dart';

/// 所有账户的余额调整审计记录，按调整时间倒序，供 Task 6 的记录查看页使用。
@riverpod
Future<List<BalanceAdjustment>> balanceAdjustmentHistory(Ref ref) {
  return getIt<AccountRepository>().getAllAdjustments();
}

/// 账户列表状态，`build()` 直接订阅仓库的响应式流，账户新增或余额变化
/// (记账/转账/手动调整)都会自动推送新列表，不需要手动 `invalidateSelf`。
@Riverpod(keepAlive: true)
class AccountList extends _$AccountList {
  AccountRepository get _repository => getIt<AccountRepository>();

  @override
  Stream<List<Account>> build() => _repository.watchAll();

  /// 新增账户，写入仓库后由 `watchAll` 的响应式流自动刷新列表状态。
  Future<void> createAccount({
    required String name,
    required AccountKind kind,
    required String currencyCode,
    required double initialBalance,
    required AccountOwnerType ownerType,
    String? ownerUid,
  }) async {
    await _repository.createAccount(
      name: name,
      kind: kind,
      currencyCode: currencyCode,
      initialBalance: initialBalance,
      ownerType: ownerType,
      ownerUid: ownerUid,
    );
  }

  /// 修改账户归属，账户流会自动把变更推送到账户管理页与共同账本。
  Future<void> setOwnerType({
    required String accountId,
    required AccountOwnerType ownerType,
    String? ownerUid,
  }) async {
    await _repository.setOwnerType(accountId, ownerType, ownerUid: ownerUid);
  }

  /// 归档账户但保留历史流水；仓库的活动账户流会自动移除该账户。
  Future<void> archiveAccount(String accountId) async {
    await _repository.archiveAccount(accountId);
  }

  /// 手动把账户余额改成 `newBalance`，仓库层会在同一事务里生成审计记录。
  ///
  /// 账户列表由 `watchAll` 自动刷新；审计历史是按需查询，因此写入成功后需要
  /// 主动作废缓存，确保仍挂载的报表页返回前台时立即读取最新记录。
  Future<void> adjustBalance({
    required String accountId,
    required double newBalance,
    required String operatorLabel,
    String? operatorUid,
    String? note,
  }) async {
    await _repository.adjustBalance(
      accountId: accountId,
      newBalance: newBalance,
      operatorLabel: operatorLabel,
      operatorUid: operatorUid,
      note: note,
    );
    ref.invalidate(balanceAdjustmentHistoryProvider);
  }
}
