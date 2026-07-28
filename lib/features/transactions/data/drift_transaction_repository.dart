import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../accounts/domain/account.dart';
import '../../sync/domain/sync_models.dart';
import '../../sync/domain/sync_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

/// `TransactionRepository` 的 drift 实现。
class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db, this._sync);

  final AppDatabase _db;
  final SyncMutationRecorder _sync;

  @override
  Future<Transaction> add({
    required TransactionType type,
    required double amount,
    required String currencyCode,
    required DateTime occurredAt,
    TransactionStatus status = TransactionStatus.settled,
    String? categoryId,
    String? accountId,
    String? fromAccountId,
    String? toAccountId,
    String? merchant,
    String? note,
    List<TransactionAttachmentDraft> attachments = const [],
  }) async {
    final draft = TransactionDraft(
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
    );
    _validateDraft(draft);
    _validateAttachments(attachments);
    final id = 'txn_${DateTime.now().microsecondsSinceEpoch}';
    await _db.transaction(() async {
      await _validateAccountCurrencies(draft);
      await _insertDraft(id: id, draft: draft, createdAt: DateTime.now());
      await _replaceAttachments(id, attachments);
      await _applyBalanceDeltas(_balanceDeltas([draft]));
    });
    return Transaction(
      id: id,
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
    );
  }

  /// 原子替换交易字段，并用新旧交易对余额的净影响更新相关账户。
  @override
  Future<Transaction> update({
    required String id,
    required TransactionType type,
    required double amount,
    required String currencyCode,
    required DateTime occurredAt,
    TransactionStatus status = TransactionStatus.settled,
    String? categoryId,
    String? accountId,
    String? fromAccountId,
    String? toAccountId,
    String? merchant,
    String? note,
    List<TransactionAttachmentDraft> attachments = const [],
  }) async {
    final draft = TransactionDraft(
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
    );
    _validateDraft(draft);
    _validateAttachments(attachments);
    String? importBatchId;
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.transactionsTable,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        throw StateError('Transaction does not exist: $id');
      }
      importBatchId = existing.importBatchId;
      await _validateAccountCurrencies(draft);
      final oldDeltas = _balanceDeltas([
        _draftFromRow(existing),
      ], reverse: true);
      final newDeltas = _balanceDeltas([draft]);
      await _applyBalanceDeltas(_mergeBalanceDeltas(oldDeltas, newDeltas));
      await (_db.update(
        _db.transactionsTable,
      )..where((table) => table.id.equals(id))).write(
        TransactionsTableCompanion(
          type: Value(type.name),
          status: Value(status.name),
          amount: Value(amount),
          currencyCode: Value(currencyCode),
          categoryId: Value(categoryId),
          accountId: Value(accountId),
          fromAccountId: Value(fromAccountId),
          toAccountId: Value(toAccountId),
          merchant: Value(merchant),
          note: Value(note),
          occurredAt: Value(occurredAt),
        ),
      );
      await _replaceAttachments(id, attachments);
      await _enqueueTransaction(
        id: id,
        draft: draft,
        createdAt: existing.createdAt,
        importBatchId: existing.importBatchId,
      );
    });
    return Transaction(
      id: id,
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
      importBatchId: importBatchId,
    );
  }

  /// 原子删除交易并反向恢复账户余额。
  @override
  Future<void> delete(String id) async {
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.transactionsTable,
      )..where((table) => table.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        throw StateError('Transaction does not exist: $id');
      }
      final attachments = await (_db.select(
        _db.transactionAttachments,
      )..where((table) => table.transactionId.equals(id))).get();
      await _applyBalanceDeltas(
        _balanceDeltas([_draftFromRow(existing)], reverse: true),
      );
      await (_db.delete(
        _db.transactionAttachments,
      )..where((table) => table.transactionId.equals(id))).go();
      await (_db.delete(
        _db.transactionsTable,
      )..where((table) => table.id.equals(id))).go();
      for (final attachment in attachments) {
        await _enqueueDelete(
          SyncEntityType.attachment,
          attachment.id,
          scopePayload: {
            'transactionId': id,
            ..._transactionAccountReferences(existing),
          },
        );
      }
      await _enqueueDelete(
        SyncEntityType.transaction,
        id,
        scopePayload: _transactionAccountReferences(existing),
      );
    });
  }

  /// 读取指定交易的附件，供编辑表单展示和保留。
  @override
  Future<List<TransactionAttachment>> getAttachments(
    String transactionId,
  ) async {
    final rows =
        await (_db.select(_db.transactionAttachments)
              ..where((table) => table.transactionId.equals(transactionId))
              ..orderBy([(table) => OrderingTerm.asc(table.createdAt)]))
            .get();
    return rows
        .map(
          (row) => TransactionAttachment(
            id: row.id,
            transactionId: row.transactionId,
            fileName: row.fileName,
            mimeType: row.mimeType,
            bytes: row.bytes,
            createdAt: row.createdAt,
            ocrCandidateJson: row.ocrCandidateJson,
          ),
        )
        .toList();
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
    String currencyCode,
    DateTime start,
    DateTime end,
  ) async {
    final sumExpr = _db.transactionsTable.amount.sum();
    final query = _db.selectOnly(_db.transactionsTable)
      ..addColumns([sumExpr])
      ..where(
        _db.transactionsTable.type.equals(TransactionType.expense.name) &
            _db.transactionsTable.status.equals(
              TransactionStatus.settled.name,
            ) &
            _db.transactionsTable.categoryId.equals(categoryId) &
            _db.transactionsTable.currencyCode.equals(currencyCode) &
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
      _validateDraft(draft);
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
        await _validateAccountCurrencies(draft);
        await _insertDraft(
          id: 'txn_${importedAt.microsecondsSinceEpoch}_$index',
          draft: draft,
          importBatchId: batchId,
          createdAt: importedAt,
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

      final drafts = rows.map(_draftFromRow).toList();
      await _applyBalanceDeltas(_balanceDeltas(drafts, reverse: true));
      final transactionIds = rows.map((row) => row.id).toList();
      final attachments = await (_db.select(
        _db.transactionAttachments,
      )..where((table) => table.transactionId.isIn(transactionIds))).get();
      await (_db.delete(
        _db.transactionAttachments,
      )..where((table) => table.transactionId.isIn(transactionIds))).go();
      await (_db.delete(
        _db.transactionsTable,
      )..where((table) => table.importBatchId.equals(batchId))).go();
      for (final attachment in attachments) {
        final transaction = rows.firstWhere(
          (row) => row.id == attachment.transactionId,
        );
        await _enqueueDelete(
          SyncEntityType.attachment,
          attachment.id,
          scopePayload: {
            'transactionId': transaction.id,
            ..._transactionAccountReferences(transaction),
          },
        );
      }
      for (final row in rows) {
        await _enqueueDelete(
          SyncEntityType.transaction,
          row.id,
          scopePayload: _transactionAccountReferences(row),
        );
      }
    });
  }

  void _validateDraft(TransactionDraft draft) {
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
          'Balance adjustments must use the account adjustment audit flow',
        );
    }
    if (draft.currencyCode.trim().isEmpty) {
      throw ArgumentError.value(
        draft.currencyCode,
        'currencyCode',
        'must not be empty',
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
      if (draft.status == TransactionStatus.pending) {
        continue;
      }
      switch (draft.type) {
        case TransactionType.expense:
          addDelta(draft.accountId!, -draft.amount);
        case TransactionType.income:
          addDelta(draft.accountId!, draft.amount);
        case TransactionType.transfer:
          addDelta(draft.fromAccountId!, -draft.amount);
          addDelta(draft.toAccountId!, draft.amount);
        case TransactionType.balanceAdjustment:
          throw StateError('Balance adjustments are not valid drafts');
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
      await _enqueueAccount(
        account.copyWith(balance: account.balance + entry.value),
      );
    }
  }

  Future<void> _insertDraft({
    required String id,
    required TransactionDraft draft,
    required DateTime createdAt,
    String? importBatchId,
  }) async {
    await _db
        .into(_db.transactionsTable)
        .insert(
          TransactionsTableCompanion.insert(
            id: id,
            type: draft.type.name,
            status: Value(draft.status.name),
            amount: draft.amount,
            currencyCode: draft.currencyCode,
            occurredAt: draft.occurredAt,
            categoryId: Value(draft.categoryId),
            accountId: Value(draft.accountId),
            fromAccountId: Value(draft.fromAccountId),
            toAccountId: Value(draft.toAccountId),
            merchant: Value(draft.merchant),
            note: Value(draft.note),
            importBatchId: Value(importBatchId),
            createdAt: createdAt,
          ),
        );
    await _enqueueTransaction(
      id: id,
      draft: draft,
      importBatchId: importBatchId,
      createdAt: createdAt,
    );
  }

  Future<void> _replaceAttachments(
    String transactionId,
    List<TransactionAttachmentDraft> attachments,
  ) async {
    final transaction = await (_db.select(
      _db.transactionsTable,
    )..where((table) => table.id.equals(transactionId))).getSingle();
    final existing = await (_db.select(
      _db.transactionAttachments,
    )..where((table) => table.transactionId.equals(transactionId))).get();
    await (_db.delete(
      _db.transactionAttachments,
    )..where((table) => table.transactionId.equals(transactionId))).go();
    for (final attachment in existing) {
      await _enqueueDelete(
        SyncEntityType.attachment,
        attachment.id,
        scopePayload: {
          'transactionId': transactionId,
          ..._transactionAccountReferences(transaction),
        },
      );
    }
    final createdAt = DateTime.now();
    for (var index = 0; index < attachments.length; index++) {
      final attachment = attachments[index];
      final id = 'att_${createdAt.microsecondsSinceEpoch}_$index';
      await _db
          .into(_db.transactionAttachments)
          .insert(
            TransactionAttachmentsCompanion.insert(
              id: id,
              transactionId: transactionId,
              fileName: attachment.fileName,
              mimeType: attachment.mimeType,
              bytes: attachment.bytes,
              ocrCandidateJson: Value(attachment.ocrCandidateJson),
              createdAt: createdAt,
            ),
          );
      await _sync.enqueueMutation(
        entityType: SyncEntityType.attachment,
        entityId: id,
        operation: SyncOperation.upsert,
        scopeType: SyncScopeType.local,
        payload: {
          'id': id,
          'transactionId': transactionId,
          'fileName': attachment.fileName,
          'mimeType': attachment.mimeType,
          'ocrCandidateJson': attachment.ocrCandidateJson,
          'byteLength': attachment.bytes.length,
          'createdAt': createdAt.toUtc().toIso8601String(),
        },
      );
    }
  }

  Future<void> _enqueueTransaction({
    required String id,
    required TransactionDraft draft,
    required DateTime createdAt,
    String? importBatchId,
  }) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.transaction,
      entityId: id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
        'id': id,
        'type': draft.type.name,
        'status': draft.status.name,
        'amount': draft.amount,
        'currencyCode': draft.currencyCode,
        'categoryId': draft.categoryId,
        'accountId': draft.accountId,
        'fromAccountId': draft.fromAccountId,
        'toAccountId': draft.toAccountId,
        'merchant': draft.merchant,
        'note': draft.note,
        'occurredAt': draft.occurredAt.toUtc().toIso8601String(),
        'importBatchId': importBatchId,
        'createdAt': createdAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueAccount(AccountRow row) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.account,
      entityId: row.id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
        'id': row.id,
        'name': row.name,
        'kind': row.kind,
        'currencyCode': row.currencyCode,
        'balance': row.balance,
        'ownerType': row.ownerType,
        'ownerUid': row.ownerUid,
        'archivedAt': row.archivedAt?.toUtc().toIso8601String(),
        'createdAt': row.createdAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueDelete(
    SyncEntityType entityType,
    String entityId, {
    Map<String, Object?> scopePayload = const {},
  }) {
    return _sync.enqueueMutation(
      entityType: entityType,
      entityId: entityId,
      operation: SyncOperation.delete,
      scopeType: SyncScopeType.local,
      payload: {
        'id': entityId,
        'deletedAt': DateTime.now().toUtc().toIso8601String(),
        ...scopePayload,
      },
    );
  }

  Map<String, Object?> _transactionAccountReferences(TransactionRow row) => {
    'accountId': row.accountId,
    'fromAccountId': row.fromAccountId,
    'toAccountId': row.toAccountId,
  };

  void _validateAttachments(List<TransactionAttachmentDraft> attachments) {
    for (final attachment in attachments) {
      if (attachment.fileName.trim().isEmpty ||
          attachment.mimeType.trim().isEmpty ||
          attachment.bytes.isEmpty) {
        throw ArgumentError('Attachment metadata and bytes must not be empty');
      }
      if (attachment.bytes.length > maxTransactionAttachmentBytes) {
        throw ArgumentError.value(
          attachment.bytes.length,
          'attachment.bytes.length',
          'must not exceed $maxTransactionAttachmentBytes bytes',
        );
      }
      final candidateJson = attachment.ocrCandidateJson;
      if (candidateJson != null) {
        if (candidateJson.length > 64 * 1024) {
          throw ArgumentError.value(
            candidateJson.length,
            'attachment.ocrCandidateJson.length',
            'must not exceed 65536 characters',
          );
        }
        final candidate = jsonDecode(candidateJson);
        if (candidate is! Map<String, Object?>) {
          throw const FormatException(
            'Attachment OCR candidate metadata must be an object',
          );
        }
      }
    }
  }

  /// 校验交易引用的活动账户都存在，且账户币种和交易币种一致。
  Future<void> _validateAccountCurrencies(TransactionDraft draft) async {
    final accountIds = {
      if (draft.accountId != null) draft.accountId!,
      if (draft.fromAccountId != null) draft.fromAccountId!,
      if (draft.toAccountId != null) draft.toAccountId!,
    };
    final accountsById = <String, AccountRow>{};
    for (final accountId in accountIds) {
      final account = await (_db.select(
        _db.accounts,
      )..where((table) => table.id.equals(accountId))).getSingleOrNull();
      if (account == null || account.archivedAt != null) {
        throw StateError('Active account does not exist: $accountId');
      }
      if (account.currencyCode != draft.currencyCode) {
        throw StateError(
          'Transaction currency ${draft.currencyCode} does not match '
          'account $accountId currency ${account.currencyCode}',
        );
      }
      accountsById[accountId] = account;
    }
    if (draft.type == TransactionType.transfer) {
      final from = accountsById[draft.fromAccountId]!;
      final to = accountsById[draft.toAccountId]!;
      final hasDifferentOwnerType = from.ownerType != to.ownerType;
      final hasDifferentIndividualOwner =
          from.ownerType == AccountOwnerType.individual.name &&
          from.ownerUid != null &&
          to.ownerUid != null &&
          from.ownerUid != to.ownerUid;
      if (hasDifferentOwnerType || hasDifferentIndividualOwner) {
        throw const TransferAccountScopeMismatch();
      }
    }
  }

  Map<String, double> _mergeBalanceDeltas(
    Map<String, double> first,
    Map<String, double> second,
  ) {
    final merged = Map<String, double>.from(first);
    for (final entry in second.entries) {
      merged.update(
        entry.key,
        (value) => value + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    merged.removeWhere((accountId, delta) => delta == 0);
    return merged;
  }

  TransactionDraft _draftFromRow(TransactionRow row) => TransactionDraft(
    type: TransactionType.values.byName(row.type),
    amount: row.amount,
    currencyCode: row.currencyCode,
    occurredAt: row.occurredAt,
    status: TransactionStatus.values.byName(row.status),
    categoryId: row.categoryId,
    accountId: row.accountId,
    fromAccountId: row.fromAccountId,
    toAccountId: row.toAccountId,
    merchant: row.merchant,
    note: row.note,
  );

  Transaction _toDomain(TransactionRow row) => Transaction(
    id: row.id,
    type: TransactionType.values.byName(row.type),
    amount: row.amount,
    currencyCode: row.currencyCode,
    occurredAt: row.occurredAt,
    status: TransactionStatus.values.byName(row.status),
    categoryId: row.categoryId,
    accountId: row.accountId,
    fromAccountId: row.fromAccountId,
    toAccountId: row.toAccountId,
    merchant: row.merchant,
    note: row.note,
    importBatchId: row.importBatchId,
  );
}
