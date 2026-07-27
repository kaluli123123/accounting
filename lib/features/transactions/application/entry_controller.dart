import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../../accounts/domain/account_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

part 'entry_controller.g.dart';

/// 记账弹窗的保存动作：组装一笔 [Transaction] 写入仓库，并按类型联动
/// 更新对应账户的余额(支出减/收入加/转账两个账户各改一边)。不持有列表
/// 状态，只是一次性命令，用完即弃(非 keepAlive)。
@riverpod
class EntryController extends _$EntryController {
  TransactionRepository get _transactions => getIt<TransactionRepository>();
  AccountRepository get _accounts => getIt<AccountRepository>();

  @override
  void build() {}

  Future<void> saveEntry({
    required TransactionType type,
    required double amount,
    required String currencyCode,
    required DateTime occurredAt,
    String? categoryId,
    String? accountId,
    String? fromAccountId,
    String? toAccountId,
    String? merchant,
    String? note,
  }) async {
    await _transactions.add(
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
    );

    switch (type) {
      case TransactionType.expense:
        await _accounts.applyBalanceDelta(accountId!, -amount);
      case TransactionType.income:
        await _accounts.applyBalanceDelta(accountId!, amount);
      case TransactionType.transfer:
        await _accounts.applyBalanceDelta(fromAccountId!, -amount);
        await _accounts.applyBalanceDelta(toAccountId!, amount);
      case TransactionType.balanceAdjustment:
        break;
    }
  }
}
