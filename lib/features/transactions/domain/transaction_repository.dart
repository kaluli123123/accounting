import 'transaction.dart';

/// 转账两端账户的个人/共同可见范围不一致，无法在不泄漏私有账户的前提下同步。
class TransferAccountScopeMismatch implements Exception {
  const TransferAccountScopeMismatch();
}

/// 交易流水数据的抽象接口，纯 Dart。`data/drift_transaction_repository.dart`
/// 是当前唯一实现(本地 drift 数据库)。
abstract interface class TransactionRepository {
  /// 写入一笔交易，id 由仓库内部生成，返回写入好的记录。
  Future<Transaction> add({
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
  });

  /// 原子修改一笔交易，并用"撤销旧余额影响 + 应用新余额影响"的净差更新账户。
  Future<Transaction> update({
    required String id,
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
  });

  /// 原子删除一笔交易并反向恢复它对账户余额造成的影响。
  Future<void> delete(String id);

  /// 返回交易的持久化附件，按创建时间排序。
  Future<List<TransactionAttachment>> getAttachments(String transactionId);

  /// 响应式查询，`start`(含) 到 `end`(不含) 之间的交易，按时间倒序。
  Stream<List<Transaction>> watchByDateRange(DateTime start, DateTime end);

  /// 非响应式查询，供导出等一次性读取场景使用。
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end);

  /// 指定分类在 `start`(含) 到 `end`(不含) 之间的支出(`type == expense`)总额，
  /// 供预算"已花费"计算复用，避免 Budget 仓库自己再写一遍查询。
  Future<double> sumExpenseByCategory(
    String categoryId,
    String currencyCode,
    DateTime start,
    DateTime end,
  );

  /// 原子写入一个导入批次，并同步更新所有受影响账户的余额。
  Future<void> importBatch(String batchId, List<TransactionDraft> drafts);

  /// 返回已导入批次摘要，按导入时间倒序。
  Future<List<ImportBatch>> getImportBatches();

  /// 原子撤销一个导入批次：先反向恢复账户余额，再删除批次流水。
  Future<void> rollbackImportBatch(String batchId);
}
