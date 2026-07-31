import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../features/sync/domain/sync_models.dart';
import '../../features/sync/domain/sync_repository.dart';
import '../database/app_database.dart';
import 'csv_transfer_service.dart';

/// 结构化备份预览；只有通过完整格式和引用校验的文档才能进入恢复步骤。
class StructuredBackupPreview {
  const StructuredBackupPreview._(
    this._data, {
    required this.exportedAt,
    required this.counts,
  });

  final _BackupData _data;
  final DateTime exportedAt;
  final Map<String, int> counts;
}

/// 导出、校验并原子恢复完整本地账本，供备份和跨系统迁移使用。
class StructuredBackupService {
  StructuredBackupService(this._db, this._sync);

  final AppDatabase _db;
  final SyncMutationRecorder _sync;

  /// 在同一数据库事务中读取所有本地业务表，避免跨表快照时间不一致。
  Future<List<int>> export() {
    return _db.transaction(() async {
      final accounts = await _db.select(_db.accounts).get();
      final categories = await _db.select(_db.categoriesTable).get();
      final subcategories = await _db.select(_db.subcategories).get();
      final transactions = await _db.select(_db.transactionsTable).get();
      final attachments = await _db.select(_db.transactionAttachments).get();
      final budgets = await _db.select(_db.budgets).get();
      final adjustments = await _db.select(_db.balanceAdjustments).get();
      final templates = await _db.select(_db.transactionTemplates).get();
      final rules = await _db.select(_db.cashFlowRules).get();
      final importBatchCounts = <String, int>{};
      final importBatchDates = <String, DateTime>{};
      for (final transaction in transactions) {
        final batchId = transaction.importBatchId;
        if (batchId == null || batchId.isEmpty) continue;
        importBatchCounts.update(
          batchId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        final currentDate = importBatchDates[batchId];
        if (currentDate == null ||
            transaction.createdAt.isBefore(currentDate)) {
          importBatchDates[batchId] = transaction.createdAt;
        }
      }
      final importBatchIds = importBatchCounts.keys.toList()..sort();
      final document = <String, Object?>{
        'format': 'accounting-structured-backup',
        'formatVersion': 3,
        'databaseSchemaVersion': _db.schemaVersion,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'importBatches': [
          for (final batchId in importBatchIds)
            {
              'id': batchId,
              'importedAt': importBatchDates[batchId]!.toIso8601String(),
              'transactionCount': importBatchCounts[batchId],
            },
        ],
        'importMappingRules': {
          'transactionHeaders': CsvTransferService.headers,
          'accountReference': 'stableIdOrUniqueExactName',
          'categoryReference': 'stableIdOrUniqueExactName',
          'unknownReference': 'reject',
          'ambiguousReference': 'reject',
        },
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
              'archivedAt': row.archivedAt?.toIso8601String(),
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
              'status': row.status,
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
        'transactionAttachments': [
          for (final row in attachments)
            {
              'id': row.id,
              'transactionId': row.transactionId,
              'fileName': row.fileName,
              'mimeType': row.mimeType,
              'bytesBase64': base64Encode(row.bytes),
              'ocrCandidateJson': row.ocrCandidateJson,
              'createdAt': row.createdAt.toIso8601String(),
            },
        ],
        'budgets': [
          for (final row in budgets)
            {
              'id': row.id,
              'categoryId': row.categoryId,
              'amountLimit': row.amountLimit,
              'currencyCode': row.currencyCode,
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
              'currencyCode': row.currencyCode,
              'operatorLabel': row.operatorLabel,
              'operatorUid': row.operatorUid,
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

  /// 解码并完整校验备份；任何字段或跨表引用异常都会拒绝进入恢复确认页。
  Future<StructuredBackupPreview> preview(Uint8List bytes) async {
    try {
      final decoded = await compute(_decodeStructuredBackupDocument, bytes);
      final data = _parseBackup(decoded);
      return StructuredBackupPreview._(
        data,
        exportedAt: _date(decoded, 'exportedAt'),
        counts: data.counts,
      );
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Invalid structured backup', error);
    }
  }

  /// 在单个数据库事务内用已校验备份替换全部业务数据，任一写入失败会回滚。
  Future<void> restore(StructuredBackupPreview preview) {
    final data = preview._data;
    return _db.transaction(() async {
      await _db.delete(_db.transactionAttachments).go();
      await _db.delete(_db.transactionsTable).go();
      await _db.delete(_db.balanceAdjustments).go();
      await _db.delete(_db.budgets).go();
      await _db.delete(_db.transactionTemplates).go();
      await _db.delete(_db.cashFlowRules).go();
      await _db.delete(_db.subcategories).go();
      await _db.delete(_db.accounts).go();
      await _db.delete(_db.categoriesTable).go();

      for (final row in data.categories) {
        await _db
            .into(_db.categoriesTable)
            .insert(
              CategoriesTableCompanion.insert(
                id: _string(row, 'id'),
                name: _string(row, 'name'),
                sortOrder: _integer(row, 'sortOrder'),
              ),
            );
      }
      for (final row in data.accounts) {
        await _db
            .into(_db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: _string(row, 'id'),
                name: _string(row, 'name'),
                kind: _string(row, 'kind'),
                currencyCode: _string(row, 'currencyCode'),
                balance: _number(row, 'balance'),
                ownerType: _string(row, 'ownerType'),
                ownerUid: Value(_optionalString(row, 'ownerUid')),
                archivedAt: Value(_optionalDate(row, 'archivedAt')),
                createdAt: _date(row, 'createdAt'),
              ),
            );
      }
      for (final row in data.subcategories) {
        await _db
            .into(_db.subcategories)
            .insert(
              SubcategoriesCompanion.insert(
                id: _string(row, 'id'),
                categoryId: _string(row, 'categoryId'),
                name: _string(row, 'name'),
                sortOrder: _integer(row, 'sortOrder'),
              ),
            );
      }
      for (final row in data.transactions) {
        await _db
            .into(_db.transactionsTable)
            .insert(
              TransactionsTableCompanion.insert(
                id: _string(row, 'id'),
                type: _string(row, 'type'),
                status: Value(_string(row, 'status')),
                amount: _number(row, 'amount'),
                currencyCode: _string(row, 'currencyCode'),
                categoryId: Value(_optionalString(row, 'categoryId')),
                accountId: Value(_optionalString(row, 'accountId')),
                fromAccountId: Value(_optionalString(row, 'fromAccountId')),
                toAccountId: Value(_optionalString(row, 'toAccountId')),
                merchant: Value(_optionalString(row, 'merchant')),
                note: Value(_optionalString(row, 'note')),
                occurredAt: _date(row, 'occurredAt'),
                importBatchId: Value(_optionalString(row, 'importBatchId')),
                createdAt: _date(row, 'createdAt'),
              ),
            );
      }
      for (final row in data.attachments) {
        await _db
            .into(_db.transactionAttachments)
            .insert(
              TransactionAttachmentsCompanion.insert(
                id: _string(row, 'id'),
                transactionId: _string(row, 'transactionId'),
                fileName: _string(row, 'fileName'),
                mimeType: _string(row, 'mimeType'),
                bytes: _bytes(row, 'bytesBase64'),
                ocrCandidateJson: Value(
                  _optionalString(row, 'ocrCandidateJson'),
                ),
                createdAt: _date(row, 'createdAt'),
              ),
            );
      }
      for (final row in data.budgets) {
        await _db
            .into(_db.budgets)
            .insert(
              BudgetsCompanion.insert(
                id: _string(row, 'id'),
                categoryId: _string(row, 'categoryId'),
                amountLimit: _number(row, 'amountLimit'),
                currencyCode: Value(
                  _optionalString(row, 'currencyCode') ?? 'CNY',
                ),
                createdAt: _date(row, 'createdAt'),
              ),
            );
      }
      for (final row in data.adjustments) {
        await _db
            .into(_db.balanceAdjustments)
            .insert(
              BalanceAdjustmentsCompanion.insert(
                id: _string(row, 'id'),
                accountId: _string(row, 'accountId'),
                previousBalance: _number(row, 'previousBalance'),
                newBalance: _number(row, 'newBalance'),
                deltaAmount: _number(row, 'deltaAmount'),
                currencyCode: Value(
                  _optionalString(row, 'currencyCode') ?? 'CNY',
                ),
                operatorLabel: _string(row, 'operatorLabel'),
                operatorUid: Value(_optionalString(row, 'operatorUid')),
                note: Value(_optionalString(row, 'note')),
                adjustedAt: _date(row, 'adjustedAt'),
              ),
            );
      }
      for (final row in data.templates) {
        await _db
            .into(_db.transactionTemplates)
            .insert(
              TransactionTemplatesCompanion.insert(
                id: _string(row, 'id'),
                name: _string(row, 'name'),
                transactionType: _string(row, 'transactionType'),
                amount: _number(row, 'amount'),
                currencyCode: _string(row, 'currencyCode'),
                categoryId: Value(_optionalString(row, 'categoryId')),
                accountId: Value(_optionalString(row, 'accountId')),
                fromAccountId: Value(_optionalString(row, 'fromAccountId')),
                toAccountId: Value(_optionalString(row, 'toAccountId')),
                merchant: Value(_optionalString(row, 'merchant')),
                note: Value(_optionalString(row, 'note')),
                isActive: Value(_boolean(row, 'isActive')),
                createdAt: _date(row, 'createdAt'),
                updatedAt: _date(row, 'updatedAt'),
              ),
            );
      }
      for (final row in data.rules) {
        await _db
            .into(_db.cashFlowRules)
            .insert(
              CashFlowRulesCompanion.insert(
                id: _string(row, 'id'),
                name: _string(row, 'name'),
                transactionType: _string(row, 'transactionType'),
                amount: _number(row, 'amount'),
                currencyCode: _string(row, 'currencyCode'),
                accountId: _string(row, 'accountId'),
                categoryId: _string(row, 'categoryId'),
                merchant: Value(_optionalString(row, 'merchant')),
                note: Value(_optionalString(row, 'note')),
                frequency: _string(row, 'frequency'),
                startDate: _date(row, 'startDate'),
                isActive: Value(_boolean(row, 'isActive')),
                createdAt: _date(row, 'createdAt'),
                updatedAt: _date(row, 'updatedAt'),
              ),
            );
      }
      await _sync.enqueueMutation(
        entityType: SyncEntityType.fullLedger,
        entityId: 'ledger',
        operation: SyncOperation.fullResync,
        scopeType: SyncScopeType.local,
      );
    });
  }

  _BackupData _parseBackup(Map<String, Object?> document) {
    if (_string(document, 'format') != 'accounting-structured-backup') {
      throw const FormatException('Unsupported backup format');
    }
    final version = _integer(document, 'formatVersion');
    if (version < 1 || version > 3) {
      throw FormatException('Unsupported backup version: $version');
    }
    _date(document, 'exportedAt');

    final data = _BackupData(
      accounts: _rows(document, 'accounts'),
      categories: _rows(document, 'categories'),
      subcategories: _rows(document, 'subcategories'),
      transactions: _rows(document, 'transactions'),
      attachments: version >= 2
          ? _rows(document, 'transactionAttachments')
          : const [],
      budgets: _rows(document, 'budgets'),
      adjustments: _rows(document, 'balanceAdjustments'),
      templates: _rows(document, 'transactionTemplates'),
      rules: _rows(document, 'cashFlowRules'),
    );
    if (version == 1) {
      final accountCurrencies = {
        for (final account in data.accounts)
          _string(account, 'id'): _string(account, 'currencyCode'),
      };
      for (final adjustment in data.adjustments) {
        adjustment['currencyCode'] =
            accountCurrencies[_string(adjustment, 'accountId')] ?? 'CNY';
      }
    }
    if (version < 3) {
      for (final transaction in data.transactions) {
        transaction['status'] = 'settled';
      }
    }
    _validateBackupData(data);
    return data;
  }

  void _validateBackupData(_BackupData data) {
    final accountIds = _uniqueIds(data.accounts, 'accounts');
    final categoryIds = _uniqueIds(data.categories, 'categories');
    final transactionIds = _uniqueIds(data.transactions, 'transactions');
    _uniqueIds(data.subcategories, 'subcategories');
    _uniqueIds(data.attachments, 'transactionAttachments');
    _uniqueIds(data.budgets, 'budgets');
    _uniqueIds(data.adjustments, 'balanceAdjustments');
    _uniqueIds(data.templates, 'transactionTemplates');
    _uniqueIds(data.rules, 'cashFlowRules');

    final accountCurrencies = <String, String>{};
    for (final row in data.accounts) {
      final id = _string(row, 'id');
      _nonEmpty(row, 'name');
      _oneOf(row, 'kind', const ['cash', 'checking', 'creditCard']);
      accountCurrencies[id] = _nonEmpty(row, 'currencyCode');
      _finiteNumber(row, 'balance');
      _oneOf(row, 'ownerType', const ['individual', 'shared']);
      _optionalString(row, 'ownerUid');
      _optionalDate(row, 'archivedAt');
      _date(row, 'createdAt');
    }
    for (final row in data.categories) {
      _nonEmpty(row, 'name');
      _integer(row, 'sortOrder');
    }
    for (final row in data.subcategories) {
      _requireReference(row, 'categoryId', categoryIds);
      _nonEmpty(row, 'name');
      _integer(row, 'sortOrder');
    }
    for (final row in data.transactions) {
      final type = _oneOf(row, 'type', const [
        'expense',
        'income',
        'transfer',
        'balanceAdjustment',
      ]);
      _oneOf(row, 'status', const ['pending', 'settled']);
      _positiveNumber(row, 'amount');
      final currencyCode = _nonEmpty(row, 'currencyCode');
      final accountId = _optionalReference(row, 'accountId', accountIds);
      final fromAccountId = _optionalReference(
        row,
        'fromAccountId',
        accountIds,
      );
      final toAccountId = _optionalReference(row, 'toAccountId', accountIds);
      final categoryId = _optionalReference(row, 'categoryId', categoryIds);
      if (type == 'transfer') {
        if (fromAccountId == null ||
            toAccountId == null ||
            fromAccountId == toAccountId) {
          throw const FormatException('Invalid transfer account references');
        }
      } else if (type != 'balanceAdjustment' &&
          (accountId == null || categoryId == null)) {
        throw const FormatException(
          'Expense and income require account and category references',
        );
      }
      for (final id in [accountId, fromAccountId, toAccountId]) {
        if (id != null && accountCurrencies[id] != currencyCode) {
          throw const FormatException('Transaction currency mismatch');
        }
      }
      _optionalString(row, 'merchant');
      _optionalString(row, 'note');
      _date(row, 'occurredAt');
      _optionalString(row, 'importBatchId');
      _date(row, 'createdAt');
    }
    for (final row in data.attachments) {
      _requireReference(row, 'transactionId', transactionIds);
      _nonEmpty(row, 'fileName');
      _nonEmpty(row, 'mimeType');
      final bytes = _bytes(row, 'bytesBase64');
      if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
        throw const FormatException('Invalid attachment size');
      }
      final candidateJson = _optionalString(row, 'ocrCandidateJson');
      if (candidateJson != null) {
        if (candidateJson.length > 64 * 1024) {
          throw const FormatException('OCR candidate metadata is too large');
        }
        final candidate = jsonDecode(candidateJson);
        if (candidate is! Map<String, Object?>) {
          throw const FormatException(
            'OCR candidate metadata must be an object',
          );
        }
      }
      _date(row, 'createdAt');
    }
    final budgetCategoryIds = <String>{};
    for (final row in data.budgets) {
      final categoryId = _requireReference(row, 'categoryId', categoryIds);
      if (!budgetCategoryIds.add(categoryId)) {
        throw const FormatException('Duplicate budget category');
      }
      _positiveNumber(row, 'amountLimit');
      final currencyCode = _optionalString(row, 'currencyCode') ?? 'CNY';
      if (currencyCode.trim().isEmpty) {
        throw const FormatException('Invalid budget currency');
      }
      _date(row, 'createdAt');
    }
    for (final row in data.adjustments) {
      final accountId = _requireReference(row, 'accountId', accountIds);
      _finiteNumber(row, 'previousBalance');
      _finiteNumber(row, 'newBalance');
      _finiteNumber(row, 'deltaAmount');
      final currencyCode = _optionalString(row, 'currencyCode') ?? 'CNY';
      if (accountCurrencies[accountId] != currencyCode) {
        throw const FormatException('Balance adjustment currency mismatch');
      }
      _nonEmpty(row, 'operatorLabel');
      _optionalString(row, 'note');
      _date(row, 'adjustedAt');
    }
    for (final row in data.templates) {
      _nonEmpty(row, 'name');
      _oneOf(row, 'transactionType', const ['expense', 'income', 'transfer']);
      _positiveNumber(row, 'amount');
      _nonEmpty(row, 'currencyCode');
      _optionalReference(row, 'categoryId', categoryIds);
      _optionalReference(row, 'accountId', accountIds);
      _optionalReference(row, 'fromAccountId', accountIds);
      _optionalReference(row, 'toAccountId', accountIds);
      _optionalString(row, 'merchant');
      _optionalString(row, 'note');
      _boolean(row, 'isActive');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }
    for (final row in data.rules) {
      _nonEmpty(row, 'name');
      _oneOf(row, 'transactionType', const ['expense', 'income']);
      _positiveNumber(row, 'amount');
      _nonEmpty(row, 'currencyCode');
      _requireReference(row, 'accountId', accountIds);
      _requireReference(row, 'categoryId', categoryIds);
      _optionalString(row, 'merchant');
      _optionalString(row, 'note');
      _oneOf(row, 'frequency', const ['once', 'weekly', 'monthly', 'yearly']);
      _date(row, 'startDate');
      _boolean(row, 'isActive');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }
  }
}

class _BackupData {
  const _BackupData({
    required this.accounts,
    required this.categories,
    required this.subcategories,
    required this.transactions,
    required this.attachments,
    required this.budgets,
    required this.adjustments,
    required this.templates,
    required this.rules,
  });

  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> subcategories;
  final List<Map<String, Object?>> transactions;
  final List<Map<String, Object?>> attachments;
  final List<Map<String, Object?>> budgets;
  final List<Map<String, Object?>> adjustments;
  final List<Map<String, Object?>> templates;
  final List<Map<String, Object?>> rules;

  Map<String, int> get counts => {
    'accounts': accounts.length,
    'categories': categories.length,
    'subcategories': subcategories.length,
    'transactions': transactions.length,
    'transactionAttachments': attachments.length,
    'budgets': budgets.length,
    'balanceAdjustments': adjustments.length,
    'transactionTemplates': templates.length,
    'cashFlowRules': rules.length,
  };
}

List<Map<String, Object?>> _rows(Map<String, Object?> document, String key) {
  final value = document[key];
  if (value is! List<Object?>) {
    throw FormatException('$key must be a list');
  }
  return value
      .map((row) {
        if (row is! Map<String, Object?>) {
          throw FormatException('$key contains a non-object row');
        }
        return row;
      })
      .toList(growable: false);
}

Set<String> _uniqueIds(List<Map<String, Object?>> rows, String tableName) {
  final ids = <String>{};
  for (final row in rows) {
    final id = _nonEmpty(row, 'id');
    if (!ids.add(id)) {
      throw FormatException('$tableName contains duplicate id $id');
    }
  }
  return ids;
}

Map<String, Object?> _decodeStructuredBackupDocument(Uint8List bytes) {
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Backup root must be an object');
  }
  return decoded;
}

String _string(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! String) {
    throw FormatException('$key must be a string');
  }
  return value;
}

String _nonEmpty(Map<String, Object?> row, String key) {
  final value = _string(row, key);
  if (value.trim().isEmpty) {
    throw FormatException('$key must not be empty');
  }
  return value;
}

String? _optionalString(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('$key must be a string or null');
  }
  return value;
}

double _number(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! num) {
    throw FormatException('$key must be a number');
  }
  return value.toDouble();
}

double _finiteNumber(Map<String, Object?> row, String key) {
  final value = _number(row, key);
  if (!value.isFinite) {
    throw FormatException('$key must be finite');
  }
  return value;
}

double _positiveNumber(Map<String, Object?> row, String key) {
  final value = _finiteNumber(row, key);
  if (value <= 0) {
    throw FormatException('$key must be positive');
  }
  return value;
}

int _integer(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! int) {
    throw FormatException('$key must be an integer');
  }
  return value;
}

bool _boolean(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is! bool) {
    throw FormatException('$key must be a boolean');
  }
  return value;
}

DateTime _date(Map<String, Object?> row, String key) {
  final value = _string(row, key);
  final date = DateTime.tryParse(value);
  if (date == null) {
    throw FormatException('$key must be an ISO-8601 date');
  }
  return date;
}

DateTime? _optionalDate(Map<String, Object?> row, String key) {
  final value = _optionalString(row, key);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) {
    throw FormatException('$key must be an ISO-8601 date or null');
  }
  return date;
}

Uint8List _bytes(Map<String, Object?> row, String key) {
  final value = _string(row, key);
  try {
    return base64Decode(value);
  } on FormatException {
    rethrow;
  } catch (error) {
    throw FormatException('$key must be valid base64', error);
  }
}

String _oneOf(Map<String, Object?> row, String key, List<String> allowed) {
  final value = _string(row, key);
  if (!allowed.contains(value)) {
    throw FormatException('$key has unsupported value $value');
  }
  return value;
}

String _requireReference(
  Map<String, Object?> row,
  String key,
  Set<String> validIds,
) {
  final value = _nonEmpty(row, key);
  if (!validIds.contains(value)) {
    throw FormatException('$key references unknown id $value');
  }
  return value;
}

String? _optionalReference(
  Map<String, Object?> row,
  String key,
  Set<String> validIds,
) {
  final value = _optionalString(row, key);
  if (value != null && !validIds.contains(value)) {
    throw FormatException('$key references unknown id $value');
  }
  return value;
}
