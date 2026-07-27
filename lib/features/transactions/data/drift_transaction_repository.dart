import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

/// `TransactionRepository` 的 drift 实现。
class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final AppDatabase _db;

  @override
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
  }) async {
    final id = 'txn_${DateTime.now().microsecondsSinceEpoch}';
    await _db.into(_db.transactionsTable).insert(
          TransactionsTableCompanion.insert(
            id: id,
            type: type.name,
            amount: amount,
            currencyCode: currencyCode,
            occurredAt: occurredAt,
            categoryId: Value(categoryId),
            accountId: Value(accountId),
            fromAccountId: Value(fromAccountId),
            toAccountId: Value(toAccountId),
            merchant: Value(merchant),
            note: Value(note),
            createdAt: DateTime.now(),
          ),
        );
    return Transaction(
      id: id,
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
  }

  @override
  Stream<List<Transaction>> watchByDateRange(DateTime start, DateTime end) {
    final query = _db.select(_db.transactionsTable)
      ..where((t) => t.occurredAt.isBiggerOrEqualValue(start) & t.occurredAt.isSmallerThanValue(end))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end) async {
    final rows = await (_db.select(_db.transactionsTable)
          ..where(
              (t) => t.occurredAt.isBiggerOrEqualValue(start) & t.occurredAt.isSmallerThanValue(end))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
        .get();
    return rows.map(_toDomain).toList();
  }

  @override
  Future<double> sumExpenseByCategory(String categoryId, DateTime start, DateTime end) async {
    final sumExpr = _db.transactionsTable.amount.sum();
    final query = _db.selectOnly(_db.transactionsTable)
      ..addColumns([sumExpr])
      ..where(_db.transactionsTable.type.equals(TransactionType.expense.name) &
          _db.transactionsTable.categoryId.equals(categoryId) &
          _db.transactionsTable.occurredAt.isBiggerOrEqualValue(start) &
          _db.transactionsTable.occurredAt.isSmallerThanValue(end));
    final row = await query.getSingle();
    return row.read(sumExpr) ?? 0.0;
  }

  Transaction _toDomain(TransactionRow row) => Transaction(
        id: row.id,
        type: TransactionType.values.byName(row.type),
        amount: row.amount,
        currencyCode: row.currencyCode,
        occurredAt: row.occurredAt,
        categoryId: row.categoryId,
        accountId: row.accountId,
        fromAccountId: row.fromAccountId,
        toAccountId: row.toAccountId,
        merchant: row.merchant,
        note: row.note,
        importBatchId: row.importBatchId,
      );
}
