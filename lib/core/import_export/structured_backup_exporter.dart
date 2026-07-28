import 'dart:convert';

import '../database/app_database.dart';

/// 导出完整、可机器读取的本地账本快照，供备份和跨系统迁移使用。
class StructuredBackupExporter {
  StructuredBackupExporter(this._db);

  final AppDatabase _db;

  /// 在同一数据库事务中读取所有本地业务表，避免跨表快照时间不一致。
  Future<List<int>> export() {
    return _db.transaction(() async {
      final accounts = await _db.select(_db.accounts).get();
      final categories = await _db.select(_db.categoriesTable).get();
      final subcategories = await _db.select(_db.subcategories).get();
      final transactions = await _db.select(_db.transactionsTable).get();
      final budgets = await _db.select(_db.budgets).get();
      final adjustments = await _db.select(_db.balanceAdjustments).get();
      final templates = await _db.select(_db.transactionTemplates).get();
      final rules = await _db.select(_db.cashFlowRules).get();
      final document = <String, Object?>{
        'format': 'accounting-structured-backup',
        'formatVersion': 1,
        'databaseSchemaVersion': _db.schemaVersion,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'accounts': [
          for (final row in accounts)
            {
              'id': row.id,
              'name': row.name,
              'kind': row.kind,
              'currencyCode': row.currencyCode,
              'balance': row.balance,
              'ownerType': row.ownerType,
              'ownerUid': row.ownerUid,
              'createdAt': row.createdAt.toIso8601String(),
            },
        ],
        'categories': [
          for (final row in categories)
            {'id': row.id, 'name': row.name, 'sortOrder': row.sortOrder},
        ],
        'subcategories': [
          for (final row in subcategories)
            {
              'id': row.id,
              'categoryId': row.categoryId,
              'name': row.name,
              'sortOrder': row.sortOrder,
            },
        ],
        'transactions': [
          for (final row in transactions)
            {
              'id': row.id,
              'type': row.type,
              'amount': row.amount,
              'currencyCode': row.currencyCode,
              'categoryId': row.categoryId,
              'accountId': row.accountId,
              'fromAccountId': row.fromAccountId,
              'toAccountId': row.toAccountId,
              'merchant': row.merchant,
              'note': row.note,
              'occurredAt': row.occurredAt.toIso8601String(),
              'importBatchId': row.importBatchId,
              'createdAt': row.createdAt.toIso8601String(),
            },
        ],
        'budgets': [
          for (final row in budgets)
            {
              'id': row.id,
              'categoryId': row.categoryId,
              'amountLimit': row.amountLimit,
              'createdAt': row.createdAt.toIso8601String(),
            },
        ],
        'balanceAdjustments': [
          for (final row in adjustments)
            {
              'id': row.id,
              'accountId': row.accountId,
              'previousBalance': row.previousBalance,
              'newBalance': row.newBalance,
              'deltaAmount': row.deltaAmount,
              'operatorLabel': row.operatorLabel,
              'note': row.note,
              'adjustedAt': row.adjustedAt.toIso8601String(),
            },
        ],
        'transactionTemplates': [
          for (final row in templates)
            {
              'id': row.id,
              'name': row.name,
              'transactionType': row.transactionType,
              'amount': row.amount,
              'currencyCode': row.currencyCode,
              'categoryId': row.categoryId,
              'accountId': row.accountId,
              'fromAccountId': row.fromAccountId,
              'toAccountId': row.toAccountId,
              'merchant': row.merchant,
              'note': row.note,
              'isActive': row.isActive,
              'createdAt': row.createdAt.toIso8601String(),
              'updatedAt': row.updatedAt.toIso8601String(),
            },
        ],
        'cashFlowRules': [
          for (final row in rules)
            {
              'id': row.id,
              'name': row.name,
              'transactionType': row.transactionType,
              'amount': row.amount,
              'currencyCode': row.currencyCode,
              'accountId': row.accountId,
              'categoryId': row.categoryId,
              'merchant': row.merchant,
              'note': row.note,
              'frequency': row.frequency,
              'startDate': row.startDate.toIso8601String(),
              'isActive': row.isActive,
              'createdAt': row.createdAt.toIso8601String(),
              'updatedAt': row.updatedAt.toIso8601String(),
            },
        ],
      };
      return utf8.encode(const JsonEncoder.withIndent('  ').convert(document));
    });
  }
}
