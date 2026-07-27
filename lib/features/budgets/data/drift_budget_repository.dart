import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';

/// `BudgetRepository` 的 drift 实现。每个分类最多一条预算(`Budgets` 表的
/// `categoryId` 唯一索引也约束了这一点)，`createBudget` 命中已有记录时
/// 走更新。
class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Budget>> getAll() async {
    final rows = await _db.select(_db.budgets).get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Budget>> watchAll() {
    return _db.select(_db.budgets).watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<Budget> createBudget({required String categoryId, required double amountLimit}) async {
    final existing =
        await (_db.select(_db.budgets)..where((t) => t.categoryId.equals(categoryId))).getSingleOrNull();
    if (existing != null) {
      await (_db.update(_db.budgets)..where((t) => t.id.equals(existing.id)))
          .write(BudgetsCompanion(amountLimit: Value(amountLimit)));
      return Budget(id: existing.id, categoryId: categoryId, amountLimit: amountLimit);
    }

    final id = 'budget_${DateTime.now().microsecondsSinceEpoch}';
    await _db.into(_db.budgets).insert(
          BudgetsCompanion.insert(
            id: id,
            categoryId: categoryId,
            amountLimit: amountLimit,
            createdAt: DateTime.now(),
          ),
        );
    return Budget(id: id, categoryId: categoryId, amountLimit: amountLimit);
  }

  @override
  Future<void> updateBudget(String budgetId, double amountLimit) async {
    await (_db.update(_db.budgets)..where((t) => t.id.equals(budgetId)))
        .write(BudgetsCompanion(amountLimit: Value(amountLimit)));
  }

  @override
  Future<void> deleteBudget(String budgetId) async {
    await (_db.delete(_db.budgets)..where((t) => t.id.equals(budgetId))).go();
  }

  Budget _toDomain(BudgetRow row) => Budget(
        id: row.id,
        categoryId: row.categoryId,
        amountLimit: row.amountLimit,
      );
}
