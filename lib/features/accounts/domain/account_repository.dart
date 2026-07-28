import 'account.dart';
import 'balance_adjustment.dart';

/// 账户数据的抽象接口，纯 Dart。`data/drift_account_repository.dart` 是
/// 当前唯一实现(本地 drift 数据库)。
abstract interface class AccountRepository {
  Future<List<Account>> getAll();

  /// 响应式账户列表，账户新增或余额变化都会推送新的一份列表。
  Stream<List<Account>> watchAll();

  /// 新增一个账户，返回创建好的账户。
  Future<Account> createAccount({
    required String name,
    required AccountKind kind,
    required String currencyCode,
    required double initialBalance,
    required AccountOwnerType ownerType,
    String? ownerUid,
  });

  /// 修改账户归属；无家庭 ID 的 `shared` 先留在本地，加入家庭后再认领。
  Future<void> setOwnerType(
    String accountId,
    AccountOwnerType ownerType, {
    String? ownerUid,
  });

  /// 归档账户但不删除历史流水；归档后不会再出现在记账账户选择和账户列表中。
  Future<void> archiveAccount(String accountId);

  /// 用户手动把账户余额改成 `newBalance`：在同一个事务里更新账户余额并
  /// 插入一条 `BalanceAdjustment` 审计记录，`deltaAmount` 由新旧余额算出。
  Future<BalanceAdjustment> adjustBalance({
    required String accountId,
    required double newBalance,
    required String operatorLabel,
    String? operatorUid,
    String? note,
  });

  /// 所有账户的余额调整记录，按调整时间倒序。
  Future<List<BalanceAdjustment>> getAllAdjustments();
}
