import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../sync/domain/sync_models.dart';
import '../../sync/domain/sync_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/cash_flow_rule.dart';
import '../domain/planning_repository.dart';
import '../domain/transaction_template.dart';

/// [PlanningRepository] 的 Drift 实现，模板和规则都保存在本地数据库。
class DriftPlanningRepository implements PlanningRepository {
  DriftPlanningRepository(this._db, this._sync);

  final AppDatabase _db;
  final SyncMutationRecorder _sync;

  @override
  Stream<List<TransactionTemplate>> watchTemplates() {
    final query = _db.select(_db.transactionTemplates)
      ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]);
    return query.watch().map((rows) => rows.map(_templateToDomain).toList());
  }

  @override
  Future<TransactionTemplate> createTemplate(
    TransactionTemplateDraft draft,
  ) async {
    _validateTemplate(draft);
    final now = DateTime.now();
    final id = 'tpl_${now.microsecondsSinceEpoch}';
    await _db.transaction(() async {
      await _db
          .into(_db.transactionTemplates)
          .insert(
            TransactionTemplatesCompanion.insert(
              id: id,
              name: draft.name.trim(),
              transactionType: draft.type.name,
              amount: draft.amount,
              currencyCode: draft.currencyCode,
              categoryId: Value(draft.categoryId),
              accountId: Value(draft.accountId),
              fromAccountId: Value(draft.fromAccountId),
              toAccountId: Value(draft.toAccountId),
              merchant: Value(_optionalText(draft.merchant)),
              note: Value(_optionalText(draft.note)),
              createdAt: now,
              updatedAt: now,
            ),
          );
      final row = await (_db.select(
        _db.transactionTemplates,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueTemplate(row);
    });
    return TransactionTemplate(
      id: id,
      name: draft.name.trim(),
      type: draft.type,
      amount: draft.amount,
      currencyCode: draft.currencyCode,
      categoryId: draft.categoryId,
      accountId: draft.accountId,
      fromAccountId: draft.fromAccountId,
      toAccountId: draft.toAccountId,
      merchant: _optionalText(draft.merchant),
      note: _optionalText(draft.note),
      isActive: true,
    );
  }

  @override
  Future<void> updateTemplate(String id, TransactionTemplateDraft draft) async {
    _validateTemplate(draft);
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.transactionTemplates,
          )..where((table) => table.id.equals(id))).write(
            TransactionTemplatesCompanion(
              name: Value(draft.name.trim()),
              transactionType: Value(draft.type.name),
              amount: Value(draft.amount),
              currencyCode: Value(draft.currencyCode),
              categoryId: Value(draft.categoryId),
              accountId: Value(draft.accountId),
              fromAccountId: Value(draft.fromAccountId),
              toAccountId: Value(draft.toAccountId),
              merchant: Value(_optionalText(draft.merchant)),
              note: Value(_optionalText(draft.note)),
              updatedAt: Value(DateTime.now()),
            ),
          );
      _ensureUpdated(updated, id);
      final row = await (_db.select(
        _db.transactionTemplates,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueTemplate(row);
    });
  }

  @override
  Future<void> setTemplateActive(String id, bool isActive) async {
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.transactionTemplates,
          )..where((table) => table.id.equals(id))).write(
            TransactionTemplatesCompanion(
              isActive: Value(isActive),
              updatedAt: Value(DateTime.now()),
            ),
          );
      _ensureUpdated(updated, id);
      final row = await (_db.select(
        _db.transactionTemplates,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueTemplate(row);
    });
  }

  @override
  Stream<List<CashFlowRule>> watchRules() {
    final query = _db.select(_db.cashFlowRules)
      ..orderBy([(table) => OrderingTerm.asc(table.startDate)]);
    return query.watch().map((rows) => rows.map(_ruleToDomain).toList());
  }

  @override
  Future<CashFlowRule> createRule(CashFlowRuleDraft draft) async {
    _validateRule(draft);
    final now = DateTime.now();
    final id = 'rule_${now.microsecondsSinceEpoch}';
    await _db.transaction(() async {
      await _db
          .into(_db.cashFlowRules)
          .insert(
            CashFlowRulesCompanion.insert(
              id: id,
              name: draft.name.trim(),
              transactionType: draft.type.name,
              amount: draft.amount,
              currencyCode: draft.currencyCode,
              accountId: draft.accountId,
              categoryId: draft.categoryId,
              merchant: Value(_optionalText(draft.merchant)),
              note: Value(_optionalText(draft.note)),
              frequency: draft.frequency.name,
              startDate: draft.startDate,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final row = await (_db.select(
        _db.cashFlowRules,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueRule(row);
    });
    return CashFlowRule(
      id: id,
      name: draft.name.trim(),
      type: draft.type,
      amount: draft.amount,
      currencyCode: draft.currencyCode,
      accountId: draft.accountId,
      categoryId: draft.categoryId,
      frequency: draft.frequency,
      startDate: draft.startDate,
      isActive: true,
      merchant: _optionalText(draft.merchant),
      note: _optionalText(draft.note),
    );
  }

  @override
  Future<void> updateRule(String id, CashFlowRuleDraft draft) async {
    _validateRule(draft);
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.cashFlowRules,
          )..where((table) => table.id.equals(id))).write(
            CashFlowRulesCompanion(
              name: Value(draft.name.trim()),
              transactionType: Value(draft.type.name),
              amount: Value(draft.amount),
              currencyCode: Value(draft.currencyCode),
              accountId: Value(draft.accountId),
              categoryId: Value(draft.categoryId),
              merchant: Value(_optionalText(draft.merchant)),
              note: Value(_optionalText(draft.note)),
              frequency: Value(draft.frequency.name),
              startDate: Value(draft.startDate),
              updatedAt: Value(DateTime.now()),
            ),
          );
      _ensureUpdated(updated, id);
      final row = await (_db.select(
        _db.cashFlowRules,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueRule(row);
    });
  }

  @override
  Future<void> setRuleActive(String id, bool isActive) async {
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.cashFlowRules,
          )..where((table) => table.id.equals(id))).write(
            CashFlowRulesCompanion(
              isActive: Value(isActive),
              updatedAt: Value(DateTime.now()),
            ),
          );
      _ensureUpdated(updated, id);
      final row = await (_db.select(
        _db.cashFlowRules,
      )..where((table) => table.id.equals(id))).getSingle();
      await _enqueueRule(row);
    });
  }

  TransactionTemplate _templateToDomain(TransactionTemplateRow row) {
    return TransactionTemplate(
      id: row.id,
      name: row.name,
      type: TransactionType.values.byName(row.transactionType),
      amount: row.amount,
      currencyCode: row.currencyCode,
      categoryId: row.categoryId,
      accountId: row.accountId,
      fromAccountId: row.fromAccountId,
      toAccountId: row.toAccountId,
      merchant: row.merchant,
      note: row.note,
      isActive: row.isActive,
    );
  }

  CashFlowRule _ruleToDomain(CashFlowRuleRow row) {
    return CashFlowRule(
      id: row.id,
      name: row.name,
      type: TransactionType.values.byName(row.transactionType),
      amount: row.amount,
      currencyCode: row.currencyCode,
      accountId: row.accountId,
      categoryId: row.categoryId,
      frequency: CashFlowFrequency.values.byName(row.frequency),
      startDate: row.startDate,
      isActive: row.isActive,
      merchant: row.merchant,
      note: row.note,
    );
  }

  Future<void> _enqueueTemplate(TransactionTemplateRow row) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.transactionTemplate,
      entityId: row.id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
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
        'createdAt': row.createdAt.toUtc().toIso8601String(),
        'updatedAt': row.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueRule(CashFlowRuleRow row) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.cashFlowRule,
      entityId: row.id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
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
        'startDate': row.startDate.toUtc().toIso8601String(),
        'isActive': row.isActive,
        'createdAt': row.createdAt.toUtc().toIso8601String(),
        'updatedAt': row.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  void _validateTemplate(TransactionTemplateDraft draft) {
    _validateCommon(draft.name, draft.amount, draft.currencyCode);
    switch (draft.type) {
      case TransactionType.expense:
      case TransactionType.income:
        if (draft.accountId == null || draft.categoryId == null) {
          throw ArgumentError(
            'Expense and income templates require accountId and categoryId',
          );
        }
      case TransactionType.transfer:
        if (draft.fromAccountId == null ||
            draft.toAccountId == null ||
            draft.fromAccountId == draft.toAccountId) {
          throw ArgumentError(
            'Transfer templates require two different accounts',
          );
        }
      case TransactionType.balanceAdjustment:
        throw ArgumentError('Balance adjustments cannot be saved as templates');
    }
  }

  void _validateRule(CashFlowRuleDraft draft) {
    _validateCommon(draft.name, draft.amount, draft.currencyCode);
    if (draft.type != TransactionType.expense &&
        draft.type != TransactionType.income) {
      throw ArgumentError('Cash flow rules only support expense or income');
    }
  }

  void _validateCommon(String name, double amount, String currencyCode) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(
        amount,
        'amount',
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

  void _ensureUpdated(int updated, String id) {
    if (updated == 0) throw StateError('Planning item does not exist: $id');
  }

  String? _optionalText(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
