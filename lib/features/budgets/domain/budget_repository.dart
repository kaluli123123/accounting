import 'budget.dart';

/// 预算数据的抽象接口，纯 Dart。`data/drift_budget_repository.dart` 是
/// 当前唯一实现(本地 drift 数据库)。
abstract interface class BudgetRepository {
  Future<List<Budget>> getAll();

  Stream<List<Budget>> watchAll();

  /// 新增一条预算；如果 `categoryId` 已经有预算，改成更新那条已有记录的
  /// 额度而不是重复插入(每个分类最多一条预算)。
  Future<Budget> createBudget({
    required String categoryId,
    required double amountLimit,
    required String currencyCode,
  });

  Future<void> updateBudget(
    String budgetId,
    double amountLimit,
    String currencyCode,
  );

  Future<void> deleteBudget(String budgetId);
}
