import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../sync/domain/sync_models.dart';
import '../../sync/domain/sync_repository.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';

/// `BudgetRepository` 的 drift 实现。每个分类最多一条预算(`Budgets` 表的
/// `categoryId` 唯一索引也约束了这一点)，`createBudget` 命中已有记录时
/// 走更新。
class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db, this._sync);

  final AppDatabase _db;
  final SyncMutationRecorder _sync;

  @override
  Future<List<Budget>> getAll() async {
    final rows = await _db.select(_db.budgets).get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Budget>> watchAll() {
    return _db
        .select(_db.budgets)
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<Budget> createBudget({
    required String categoryId,
    required double amountLimit,
    required String currencyCode,
  }) async {
    _validateInput(amountLimit, currencyCode);
    late String id;
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.budgets)
                ..where((table) => table.categoryId.equals(categoryId)))
              .getSingleOrNull();
      if (existing != null) {
        id = existing.id;
        await (_db.update(
          _db.budgets,
        )..where((table) => table.id.equals(id))).write(
          BudgetsCompanion(
            amountLimit: Value(amountLimit),
            currencyCode: Value(currencyCode),
          ),
        );
      } else {
        final createdAt = DateTime.now();
        id = 'budget_${createdAt.microsecondsSinceEpoch}';
        await _db
            .into(_db.budgets)
            .insert(
              BudgetsCompanion.insert(
                id: id,
                categoryId: categoryId,
                amountLimit: amountLimit,
                currencyCode: Value(currencyCode),
                createdAt: createdAt,
              ),
            );
      }
      final row = await (_db.select(
        _db.budgets,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueBudget(row);
    });
    return Budget(
      id: id,
      categoryId: categoryId,
      amountLimit: amountLimit,
      currencyCode: currencyCode,
    );
  }

  @override
  Future<void> updateBudget(
    String budgetId,
    double amountLimit,
    String currencyCode,
  ) async {
    _validateInput(amountLimit, currencyCode);
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.budgets,
          )..where((table) => table.id.equals(budgetId))).write(
            BudgetsCompanion(
              amountLimit: Value(amountLimit),
              currencyCode: Value(currencyCode),
            ),
          );
      if (updated == 0) {
        throw StateError('Budget does not exist: $budgetId');
      }
      final row = await (_db.select(
        _db.budgets,
      )..where((table) => table.id.equals(budgetId))).getSingle();
      await _enqueueBudget(row);
    });
  }

  @override
  Future<void> deleteBudget(String budgetId) async {
    await _db.transaction(() async {
      final deleted = await (_db.delete(
        _db.budgets,
      )..where((table) => table.id.equals(budgetId))).go();
      if (deleted > 0) {
        await _sync.enqueueMutation(
          entityType: SyncEntityType.budget,
          entityId: budgetId,
          operation: SyncOperation.delete,
          scopeType: SyncScopeType.local,
          payload: {
            'id': budgetId,
            'deletedAt': DateTime.now().toUtc().toIso8601String(),
          },
        );
      }
    });
  }

  Budget _toDomain(BudgetRow row) => Budget(
    id: row.id,
    categoryId: row.categoryId,
    amountLimit: row.amountLimit,
    currencyCode: row.currencyCode,
  );

  Future<void> _enqueueBudget(BudgetRow row) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.budget,
      entityId: row.id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
        'id': row.id,
        'categoryId': row.categoryId,
        'amountLimit': row.amountLimit,
        'currencyCode': row.currencyCode,
        'createdAt': row.createdAt.toUtc().toIso8601String(),
      },
    );
  }

  void _validateInput(double amountLimit, String currencyCode) {
    if (!amountLimit.isFinite || amountLimit <= 0) {
      throw ArgumentError.value(
        amountLimit,
        'amountLimit',
        'must be a finite positive value',
      );
    }
    if (currencyCode.trim().isEmpty) {
      throw ArgumentError.value(
        currencyCode,
        'currencyCode',
        'must not be empty',
      );
    }
  }
}
