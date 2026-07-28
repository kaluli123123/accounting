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
    await _db
        .into(_db.transactionsTable)
        .insert(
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
      ..where(
        (t) =>
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerThanValue(end),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end) async {
    final rows =
        await (_db.select(_db.transactionsTable)
              ..where(
                (t) =>
                    t.occurredAt.isBiggerOrEqualValue(start) &
                    t.occurredAt.isSmallerThanValue(end),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    return rows.map(_toDomain).toList();
  }

  @override
  Future<double> sumExpenseByCategory(
    String categoryId,
    DateTime start,
    DateTime end,
  ) async {
    final sumExpr = _db.transactionsTable.amount.sum();
    final query = _db.selectOnly(_db.transactionsTable)
      ..addColumns([sumExpr])
      ..where(
        _db.transactionsTable.type.equals(TransactionType.expense.name) &
            _db.transactionsTable.categoryId.equals(categoryId) &
            _db.transactionsTable.occurredAt.isBiggerOrEqualValue(start) &
            _db.transactionsTable.occurredAt.isSmallerThanValue(end),
      );
    final row = await query.getSingle();
    return row.read(sumExpr) ?? 0.0;
  }

  /// 在单个数据库事务内写入导入流水，并按净变动更新相关账户余额。
  @override
  Future<void> importBatch(
    String batchId,
    List<TransactionDraft> drafts,
  ) async {
    if (batchId.trim().isEmpty) {
      throw ArgumentError.value(batchId, 'batchId', 'must not be empty');
    }
    if (drafts.isEmpty) {
      throw ArgumentError.value(drafts, 'drafts', 'must not be empty');
    }
    for (final draft in drafts) {
      _validateImportDraft(draft);
    }

    await _db.transaction(() async {
      final duplicateBatch =
          await (_db.select(_db.transactionsTable)
                ..where((table) => table.importBatchId.equals(batchId))
                ..limit(1))
              .getSingleOrNull();
      if (duplicateBatch != null) {
        throw StateError('Import batch already exists: $batchId');
      }

      final importedAt = DateTime.now();
      for (var index = 0; index < drafts.length; index++) {
        final draft = drafts[index];
        await _db
            .into(_db.transactionsTable)
            .insert(
              TransactionsTableCompanion.insert(
                id: 'txn_${importedAt.microsecondsSinceEpoch}_$index',
                type: draft.type.name,
                amount: draft.amount,
                currencyCode: draft.currencyCode,
                occurredAt: draft.occurredAt,
                categoryId: Value(draft.categoryId),
                accountId: Value(draft.accountId),
                fromAccountId: Value(draft.fromAccountId),
                toAccountId: Value(draft.toAccountId),
                merchant: Value(draft.merchant),
                note: Value(draft.note),
                importBatchId: Value(batchId),
                createdAt: importedAt,
              ),
            );
      }
      await _applyBalanceDeltas(_balanceDeltas(drafts));
    });
  }

  /// 聚合返回历史导入批次，供设置页展示和撤销。
  @override
  Future<List<ImportBatch>> getImportBatches() async {
    final rows =
        await (_db.select(_db.transactionsTable)
              ..where((table) => table.importBatchId.isNotNull())
              ..orderBy([(table) => OrderingTerm.desc(table.createdAt)]))
            .get();
    final batches = <String, ImportBatch>{};
    for (final row in rows) {
      final batchId = row.importBatchId;
      if (batchId == null) {
        continue;
      }
      final existing = batches[batchId];
      batches[batchId] = ImportBatch(
        id: batchId,
        importedAt: existing?.importedAt ?? row.createdAt,
        transactionCount: (existing?.transactionCount ?? 0) + 1,
      );
    }
    return batches.values.toList();
  }

  /// 撤销指定批次，并在同一事务内反向恢复账户余额。
  @override
  Future<void> rollbackImportBatch(String batchId) async {
    await _db.transaction(() async {
      final rows = await (_db.select(
        _db.transactionsTable,
      )..where((table) => table.importBatchId.equals(batchId))).get();
      if (rows.isEmpty) {
        throw StateError('Import batch does not exist: $batchId');
      }

      final drafts = rows
          .map(
            (row) => TransactionDraft(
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
            ),
          )
          .toList();
      await _applyBalanceDeltas(_balanceDeltas(drafts, reverse: true));
      await (_db.delete(
        _db.transactionsTable,
      )..where((table) => table.importBatchId.equals(batchId))).go();
    });
  }

  void _validateImportDraft(TransactionDraft draft) {
    if (!draft.amount.isFinite || draft.amount <= 0) {
      throw ArgumentError.value(
        draft.amount,
        'amount',
        'must be a finite positive value',
      );
    }
    switch (draft.type) {
      case TransactionType.expense:
      case TransactionType.income:
        if (draft.categoryId == null || draft.accountId == null) {
          throw ArgumentError(
            'Expense and income imports require categoryId and accountId',
          );
        }
      case TransactionType.transfer:
        if (draft.fromAccountId == null ||
            draft.toAccountId == null ||
            draft.fromAccountId == draft.toAccountId) {
          throw ArgumentError(
            'Transfer imports require two different accounts',
          );
        }
      case TransactionType.balanceAdjustment:
        throw ArgumentError(
          'Balance adjustments cannot be imported as transactions',
        );
    }
  }

  Map<String, double> _balanceDeltas(
    Iterable<TransactionDraft> drafts, {
    bool reverse = false,
  }) {
    final deltas = <String, double>{};
    void addDelta(String accountId, double amount) {
      deltas.update(
        accountId,
        (value) => value + amount,
        ifAbsent: () => amount,
      );
    }

    for (final draft in drafts) {
      switch (draft.type) {
        case TransactionType.expense:
          addDelta(draft.accountId!, -draft.amount);
        case TransactionType.income:
          addDelta(draft.accountId!, draft.amount);
        case TransactionType.transfer:
          addDelta(draft.fromAccountId!, -draft.amount);
          addDelta(draft.toAccountId!, draft.amount);
        case TransactionType.balanceAdjustment:
          throw StateError('Balance adjustments are not valid import drafts');
      }
    }
    if (!reverse) {
      return deltas;
    }
    return deltas.map((accountId, amount) => MapEntry(accountId, -amount));
  }

  Future<void> _applyBalanceDeltas(Map<String, double> deltas) async {
    for (final entry in deltas.entries) {
      final account = await (_db.select(
        _db.accounts,
      )..where((table) => table.id.equals(entry.key))).getSingleOrNull();
      if (account == null) {
        throw StateError('Account does not exist: ${entry.key}');
      }
      await (_db.update(
        _db.accounts,
      )..where((table) => table.id.equals(entry.key))).write(
        AccountsCompanion(balance: Value(account.balance + entry.value)),
      );
    }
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
