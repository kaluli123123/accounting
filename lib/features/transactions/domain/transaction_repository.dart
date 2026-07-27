import 'transaction.dart';

/// 交易流水数据的抽象接口，纯 Dart。`data/drift_transaction_repository.dart`
/// 是当前唯一实现(本地 drift 数据库)。
abstract interface class TransactionRepository {
  /// 写入一笔交易，id 由仓库内部生成，返回写入好的记录。
  Future<Transaction> add({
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
  });

  /// 响应式查询，`start`(含) 到 `end`(不含) 之间的交易，按时间倒序。
  Stream<List<Transaction>> watchByDateRange(DateTime start, DateTime end);

  /// 非响应式查询，供导出等一次性读取场景使用。
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end);

  /// 指定分类在 `start`(含) 到 `end`(不含) 之间的支出(`type == expense`)总额，
  /// 供预算"已花费"计算复用，避免 Budget 仓库自己再写一遍查询。
  Future<double> sumExpenseByCategory(String categoryId, DateTime start, DateTime end);
}
