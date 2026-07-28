/// 预算领域实体：按一级分类设置的月度额度。"已花费"不在这里存储，由
/// application 层实时从 `TransactionRepository` 的数据算出(见
/// `budget_providers.dart` 的 `BudgetWithSpent`)，避免和交易数据不一致。
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.amountLimit,
    required this.currencyCode,
  });

  final String id;
  final String categoryId;
  final double amountLimit;
  final String currencyCode;
}
