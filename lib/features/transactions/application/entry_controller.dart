import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

part 'entry_controller.g.dart';

/// 记账弹窗的保存动作：把新增或编辑命令交给交易仓库，仓库在同一个数据库
/// 事务内写流水并联动账户余额。不持有列表状态，只是一次性命令。
@riverpod
class EntryController extends _$EntryController {
  TransactionRepository get _transactions => getIt<TransactionRepository>();

  @override
  void build() {}

  Future<void> saveEntry({
    String? transactionId,
    required TransactionType type,
    required double amount,
    required String currencyCode,
    required DateTime occurredAt,
    TransactionStatus status = TransactionStatus.settled,
    String? categoryId,
    String? accountId,
    String? fromAccountId,
    String? toAccountId,
    String? merchant,
    String? note,
    List<TransactionAttachmentDraft> attachments = const [],
  }) async {
    if (transactionId == null) {
      await _transactions.add(
        type: type,
        amount: amount,
        currencyCode: currencyCode,
        occurredAt: occurredAt,
        status: status,
        categoryId: categoryId,
        accountId: accountId,
        fromAccountId: fromAccountId,
        toAccountId: toAccountId,
        merchant: merchant,
        note: note,
        attachments: attachments,
      );
      return;
    }
    await _transactions.update(
      id: transactionId,
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
      attachments: attachments,
    );
  }

  /// 删除交易并由仓库原子恢复账户余额。
  Future<void> deleteEntry(String transactionId) {
    return _transactions.delete(transactionId);
  }

  /// 读取编辑表单需要展示和保留的已持久化附件。
  Future<List<TransactionAttachment>> loadAttachments(String transactionId) {
    return _transactions.getAttachments(transactionId);
  }
}
