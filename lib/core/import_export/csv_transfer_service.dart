import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';

import '../../features/accounts/domain/account_repository.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../categories/domain/category_repository.dart';

/// CSV 单行导入失败的稳定错误码，由 presentation 层转换成当前语言文案。
enum CsvImportIssueCode {
  missingRequiredHeaders,
  invalidColumnCount,
  invalidDate,
  invalidType,
  invalidStatus,
  invalidAmount,
  invalidCurrency,
  currencyMismatch,
  missingCategory,
  unknownCategory,
  ambiguousCategory,
  missingAccount,
  unknownAccount,
  ambiguousAccount,
  sameTransferAccount,
}

/// CSV 导入问题，保留原文件行号及可选的问题值，供预览页定位。
class CsvImportIssue {
  const CsvImportIssue({
    required this.rowNumber,
    required this.code,
    this.value,
  });

  final int rowNumber;
  final CsvImportIssueCode code;
  final String? value;
}

/// CSV 解析和查重后的只读预览，只有 [candidates] 会在确认后入库。
class CsvImportPreview {
  CsvImportPreview({
    required this.fileName,
    required this.totalRows,
    required List<TransactionDraft> candidates,
    required this.duplicateCount,
    required List<CsvImportIssue> issues,
  }) : candidates = List.unmodifiable(candidates),
       issues = List.unmodifiable(issues);

  final String fileName;
  final int totalRows;
  final List<TransactionDraft> candidates;
  final int duplicateCount;
  final List<CsvImportIssue> issues;

  int get importableCount => candidates.length;

  int get failedCount => issues.map((issue) => issue.rowNumber).toSet().length;
}

/// CSV/Excel 导入、CSV 导出与批次回滚的应用服务。
///
/// 文件格式保留稳定 ID，同时附带名称方便人工阅读；解析只接受可验证的
/// 账户/分类引用，避免把未知文本静默写入财务数据。
class CsvTransferService {
  CsvTransferService(
    this._transactionRepository,
    this._categoryRepository,
    this._accountRepository,
  );

  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final AccountRepository _accountRepository;

  static const headers = <String>[
    'occurredAt',
    'type',
    'status',
    'amount',
    'currencyCode',
    'categoryId',
    'categoryName',
    'accountId',
    'accountName',
    'fromAccountId',
    'fromAccountName',
    'toAccountId',
    'toAccountName',
    'merchant',
    'note',
  ];

  static const _requiredHeaders = <String>[
    'occurredAt',
    'type',
    'amount',
    'currencyCode',
  ];

  /// 在后台 isolate 解码 CSV，并校验引用、字段和重复流水。
  Future<CsvImportPreview> preview(Uint8List bytes, String fileName) async {
    final decodedRows = await compute(_decodeCsv, bytes);
    return _previewRows(decodedRows, fileName);
  }

  /// 在后台 isolate 解码 `.xlsx`，再复用与 CSV 完全相同的预览校验链路。
  ///
  /// 除标准英文列名外，也兼容本应用现有 Excel 导出的"流水"工作表。
  Future<CsvImportPreview> previewExcel(
    Uint8List bytes,
    String fileName,
  ) async {
    final decodedRows = await compute(_decodeExcel, bytes);
    return _previewRows(decodedRows, fileName);
  }

  Future<CsvImportPreview> _previewRows(
    List<List<String>> decodedRows,
    String fileName,
  ) async {
    if (decodedRows.isEmpty) {
      return CsvImportPreview(
        fileName: fileName,
        totalRows: 0,
        candidates: const [],
        duplicateCount: 0,
        issues: const [
          CsvImportIssue(
            rowNumber: 1,
            code: CsvImportIssueCode.missingRequiredHeaders,
          ),
        ],
      );
    }

    final headerRow = decodedRows.first.map((cell) => cell.trim()).toList();
    final missingHeaders = _requiredHeaders
        .where((header) => !headerRow.contains(header))
        .toList();
    if (missingHeaders.isNotEmpty) {
      return CsvImportPreview(
        fileName: fileName,
        totalRows: decodedRows.length - 1,
        candidates: const [],
        duplicateCount: 0,
        issues: [
          CsvImportIssue(
            rowNumber: 1,
            code: CsvImportIssueCode.missingRequiredHeaders,
            value: missingHeaders.join(', '),
          ),
        ],
      );
    }

    final categories = await _categoryRepository.getAll();
    final accounts = await _accountRepository.getAll();
    final categoryIndex = _ReferenceIndex(
      categories.map((category) => (id: category.id, name: category.name)),
    );
    final accountIndex = _ReferenceIndex(
      accounts.map((account) => (id: account.id, name: account.name)),
    );
    final accountCurrencyCodes = {
      for (final account in accounts) account.id: account.currencyCode,
    };

    final candidates = <TransactionDraft>[];
    final issues = <CsvImportIssue>[];
    for (var index = 1; index < decodedRows.length; index++) {
      final cells = decodedRows[index];
      if (cells.every((cell) => cell.trim().isEmpty)) {
        continue;
      }
      final rowNumber = index + 1;
      if (cells.length != headerRow.length) {
        issues.add(
          CsvImportIssue(
            rowNumber: rowNumber,
            code: CsvImportIssueCode.invalidColumnCount,
          ),
        );
        continue;
      }
      final row = <String, String>{
        for (var cellIndex = 0; cellIndex < headerRow.length; cellIndex++)
          headerRow[cellIndex]: cells[cellIndex].trim(),
      };
      final draft = _parseDraft(
        row,
        rowNumber,
        categoryIndex,
        accountIndex,
        accountCurrencyCodes,
        issues,
      );
      if (draft != null) {
        candidates.add(draft);
      }
    }

    var duplicateCount = 0;
    final uniqueCandidates = <TransactionDraft>[];
    final seenFingerprints = <String>{};
    if (candidates.isNotEmpty) {
      final dates = candidates.map((draft) => draft.occurredAt);
      final start = dates.reduce(
        (left, right) => left.isBefore(right) ? left : right,
      );
      final last = dates.reduce(
        (left, right) => left.isAfter(right) ? left : right,
      );
      final existing = await _transactionRepository.getByDateRange(
        start,
        // Drift 当前把 DateTime 按整秒存储；只加 1 微秒会在绑定 SQL 参数时
        // 再次截回同一秒，导致时间范围最后一笔既有流水被排除、漏判重复。
        last.add(const Duration(seconds: 1)),
      );
      seenFingerprints.addAll(existing.map(_transactionFingerprint));

      for (final draft in candidates) {
        if (!seenFingerprints.add(_draftFingerprint(draft))) {
          duplicateCount++;
          continue;
        }
        uniqueCandidates.add(draft);
      }
    }

    return CsvImportPreview(
      fileName: fileName,
      totalRows: decodedRows
          .skip(1)
          .where((row) => row.any((cell) => cell.trim().isNotEmpty))
          .length,
      candidates: uniqueCandidates,
      duplicateCount: duplicateCount,
      issues: issues,
    );
  }

  /// 将预览中的有效候选项作为一个可回滚批次原子写入。
  Future<ImportBatch> commit(CsvImportPreview preview) async {
    if (preview.candidates.isEmpty) {
      throw StateError('CSV preview has no importable transactions');
    }
    final importedAt = DateTime.now();
    final batchId = 'import_${importedAt.microsecondsSinceEpoch}';
    await _transactionRepository.importBatch(batchId, preview.candidates);
    return ImportBatch(
      id: batchId,
      importedAt: importedAt,
      transactionCount: preview.candidates.length,
    );
  }

  /// 返回可撤销的历史导入批次。
  Future<List<ImportBatch>> getImportBatches() =>
      _transactionRepository.getImportBatches();

  /// 撤销指定导入批次及其账户余额影响。
  Future<void> rollback(String batchId) =>
      _transactionRepository.rollbackImportBatch(batchId);

  /// 导出 `start`(含)到 `end`(不含)的稳定 CSV 格式，首部写入 UTF-8 BOM。
  Future<Uint8List> export(DateTime start, DateTime end) async {
    if (!end.isAfter(start)) {
      throw ArgumentError('end must be after start');
    }
    final transactions = await _transactionRepository.getByDateRange(
      start,
      end,
    );
    final categories = await _categoryRepository.getAll();
    final accounts = await _accountRepository.getAll();
    final categoryNames = {
      for (final category in categories) category.id: category.name,
    };
    final accountNames = {
      for (final account in accounts) account.id: account.name,
    };
    final rows = <List<Object?>>[
      headers,
      for (final transaction in transactions)
        [
          transaction.occurredAt.toIso8601String(),
          transaction.type.name,
          transaction.status.name,
          transaction.amount,
          transaction.currencyCode,
          transaction.categoryId ?? '',
          categoryNames[transaction.categoryId] ?? '',
          transaction.accountId ?? '',
          accountNames[transaction.accountId] ?? '',
          transaction.fromAccountId ?? '',
          accountNames[transaction.fromAccountId] ?? '',
          transaction.toAccountId ?? '',
          accountNames[transaction.toAccountId] ?? '',
          transaction.merchant ?? '',
          transaction.note ?? '',
        ],
    ];
    return Uint8List.fromList(utf8.encode('\ufeff${csv.encode(rows)}'));
  }

  TransactionDraft? _parseDraft(
    Map<String, String> row,
    int rowNumber,
    _ReferenceIndex categoryIndex,
    _ReferenceIndex accountIndex,
    Map<String, String> accountCurrencyCodes,
    List<CsvImportIssue> issues,
  ) {
    final issueCount = issues.length;
    final occurredAt = DateTime.tryParse(row['occurredAt'] ?? '');
    if (occurredAt == null) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.invalidDate,
          value: row['occurredAt'],
        ),
      );
    }
    final type = _parseType(row['type'] ?? '');
    if (type == null) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.invalidType,
          value: row['type'],
        ),
      );
    }
    final status = _parseStatus(row['status'] ?? '');
    if (status == null) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.invalidStatus,
          value: row['status'],
        ),
      );
    }
    final amount = double.tryParse(row['amount'] ?? '');
    if (amount == null || !amount.isFinite || amount <= 0) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.invalidAmount,
          value: row['amount'],
        ),
      );
    }
    var currencyCode = (row['currencyCode'] ?? '').toUpperCase();
    if (type == null || status == null) {
      return null;
    }

    String? categoryId;
    String? accountId;
    String? fromAccountId;
    String? toAccountId;
    switch (type) {
      case TransactionType.expense:
      case TransactionType.income:
        categoryId = _resolveReference(
          categoryIndex,
          row['categoryId'] ?? '',
          row['categoryName'] ?? '',
          rowNumber,
          CsvImportIssueCode.missingCategory,
          CsvImportIssueCode.unknownCategory,
          CsvImportIssueCode.ambiguousCategory,
          issues,
        );
        accountId = _resolveReference(
          accountIndex,
          row['accountId'] ?? '',
          row['accountName'] ?? '',
          rowNumber,
          CsvImportIssueCode.missingAccount,
          CsvImportIssueCode.unknownAccount,
          CsvImportIssueCode.ambiguousAccount,
          issues,
        );
      case TransactionType.transfer:
        fromAccountId = _resolveReference(
          accountIndex,
          row['fromAccountId'] ?? '',
          row['fromAccountName'] ?? '',
          rowNumber,
          CsvImportIssueCode.missingAccount,
          CsvImportIssueCode.unknownAccount,
          CsvImportIssueCode.ambiguousAccount,
          issues,
        );
        toAccountId = _resolveReference(
          accountIndex,
          row['toAccountId'] ?? '',
          row['toAccountName'] ?? '',
          rowNumber,
          CsvImportIssueCode.missingAccount,
          CsvImportIssueCode.unknownAccount,
          CsvImportIssueCode.ambiguousAccount,
          issues,
        );
        if (fromAccountId != null && fromAccountId == toAccountId) {
          issues.add(
            CsvImportIssue(
              rowNumber: rowNumber,
              code: CsvImportIssueCode.sameTransferAccount,
            ),
          );
        }
      case TransactionType.balanceAdjustment:
        issues.add(
          CsvImportIssue(
            rowNumber: rowNumber,
            code: CsvImportIssueCode.invalidType,
            value: type.name,
          ),
        );
    }
    final referencedAccountIds = [
      accountId,
      fromAccountId,
      toAccountId,
    ].whereType<String>();
    final referencedCurrencyCodes = referencedAccountIds
        .map((id) => accountCurrencyCodes[id])
        .whereType<String>()
        .toSet();
    if (currencyCode.isEmpty && referencedCurrencyCodes.length == 1) {
      currencyCode = referencedCurrencyCodes.single;
    }
    if (currencyCode.isEmpty) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.invalidCurrency,
        ),
      );
    } else if (referencedCurrencyCodes.any((code) => code != currencyCode)) {
      issues.add(
        CsvImportIssue(
          rowNumber: rowNumber,
          code: CsvImportIssueCode.currencyMismatch,
          value: currencyCode,
        ),
      );
    }
    if (issues.length != issueCount ||
        occurredAt == null ||
        amount == null ||
        currencyCode.isEmpty) {
      return null;
    }
    return TransactionDraft(
      type: type,
      amount: amount,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      status: status,
      categoryId: categoryId,
      accountId: accountId,
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      merchant: _nullIfEmpty(row['merchant']),
      note: _nullIfEmpty(row['note']),
    );
  }

  String? _resolveReference(
    _ReferenceIndex index,
    String id,
    String name,
    int rowNumber,
    CsvImportIssueCode missingCode,
    CsvImportIssueCode unknownCode,
    CsvImportIssueCode ambiguousCode,
    List<CsvImportIssue> issues,
  ) {
    final resolution = index.resolve(id, name);
    switch (resolution.status) {
      case _ReferenceStatus.found:
        return resolution.id;
      case _ReferenceStatus.missing:
        issues.add(CsvImportIssue(rowNumber: rowNumber, code: missingCode));
      case _ReferenceStatus.unknown:
        issues.add(
          CsvImportIssue(
            rowNumber: rowNumber,
            code: unknownCode,
            value: id.isNotEmpty ? id : name,
          ),
        );
      case _ReferenceStatus.ambiguous:
        issues.add(
          CsvImportIssue(
            rowNumber: rowNumber,
            code: ambiguousCode,
            value: name,
          ),
        );
    }
    return null;
  }

  TransactionType? _parseType(String value) => switch (value) {
    'expense' || '支出' => TransactionType.expense,
    'income' || '收入' => TransactionType.income,
    'transfer' || '转账' => TransactionType.transfer,
    _ => null,
  };

  TransactionStatus? _parseStatus(String value) => switch (value) {
    '' || 'settled' || '已结算' => TransactionStatus.settled,
    'pending' || '待处理' => TransactionStatus.pending,
    _ => null,
  };

  String? _nullIfEmpty(String? value) =>
      value == null || value.isEmpty ? null : value;

  String _transactionFingerprint(Transaction transaction) => _fingerprint(
    type: transaction.type,
    status: transaction.status,
    amount: transaction.amount,
    currencyCode: transaction.currencyCode,
    occurredAt: transaction.occurredAt,
    categoryId: transaction.categoryId,
    accountId: transaction.accountId,
    fromAccountId: transaction.fromAccountId,
    toAccountId: transaction.toAccountId,
    merchant: transaction.merchant,
    note: transaction.note,
  );

  String _draftFingerprint(TransactionDraft draft) => _fingerprint(
    type: draft.type,
    status: draft.status,
    amount: draft.amount,
    currencyCode: draft.currencyCode,
    occurredAt: draft.occurredAt,
    categoryId: draft.categoryId,
    accountId: draft.accountId,
    fromAccountId: draft.fromAccountId,
    toAccountId: draft.toAccountId,
    merchant: draft.merchant,
    note: draft.note,
  );

  String _fingerprint({
    required TransactionType type,
    required TransactionStatus status,
    required double amount,
    required String currencyCode,
    required DateTime occurredAt,
    String? categoryId,
    String? accountId,
    String? fromAccountId,
    String? toAccountId,
    String? merchant,
    String? note,
  }) => [
    type.name,
    status.name,
    amount.toString(),
    currencyCode,
    // 数据库存储精度为整秒；指纹同样归一化到整秒，避免 CSV/Excel 携带的
    // 毫秒或微秒在落库后消失，下一次导入却被误判成一条新流水。
    (occurredAt.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond)
        .toString(),
    categoryId ?? '',
    accountId ?? '',
    fromAccountId ?? '',
    toAccountId ?? '',
    merchant ?? '',
    note ?? '',
  ].join('\u001f');
}

enum _ReferenceStatus { found, missing, unknown, ambiguous }

class _ReferenceResolution {
  const _ReferenceResolution(this.status, [this.id]);

  final _ReferenceStatus status;
  final String? id;
}

class _ReferenceIndex {
  _ReferenceIndex(Iterable<({String id, String name})> references)
    : _byId = {
        for (final reference in references) reference.id: reference.name,
      },
      _idsByName = _groupByName(references);

  final Map<String, String> _byId;
  final Map<String, List<String>> _idsByName;

  _ReferenceResolution resolve(String id, String name) {
    if (id.isNotEmpty) {
      return _byId.containsKey(id)
          ? _ReferenceResolution(_ReferenceStatus.found, id)
          : const _ReferenceResolution(_ReferenceStatus.unknown);
    }
    if (name.isEmpty) {
      return const _ReferenceResolution(_ReferenceStatus.missing);
    }
    final ids = _idsByName[name];
    if (ids == null) {
      return const _ReferenceResolution(_ReferenceStatus.unknown);
    }
    if (ids.length > 1) {
      return const _ReferenceResolution(_ReferenceStatus.ambiguous);
    }
    return _ReferenceResolution(_ReferenceStatus.found, ids.single);
  }

  static Map<String, List<String>> _groupByName(
    Iterable<({String id, String name})> references,
  ) {
    final result = <String, List<String>>{};
    for (final reference in references) {
      result.putIfAbsent(reference.name, () => []).add(reference.id);
    }
    return result;
  }
}

List<List<String>> _decodeCsv(Uint8List bytes) => csv
    .decode(utf8.decode(bytes).replaceFirst('\ufeff', ''))
    .map((row) => row.map((cell) => cell?.toString() ?? '').toList())
    .toList();

const _legacyExcelHeaders = <String>[
  '日期',
  '类型',
  '分类',
  '转出账户',
  '转入账户',
  '商家',
  '备注',
  '金额',
];

List<List<String>> _decodeExcel(Uint8List bytes) {
  final workbook = Excel.decodeBytes(bytes);
  List<List<String>>? fallbackRows;
  for (final sheet in workbook.tables.values) {
    final rows = sheet.rows
        .map(
          (row) => row
              .map((cell) => _excelCellText(cell?.value))
              .toList(growable: false),
        )
        .toList(growable: false);
    if (rows.isEmpty) {
      continue;
    }
    fallbackRows ??= rows;
    final header = rows.first.map((cell) => cell.trim()).toList();
    if (_hasCanonicalHeaders(header)) {
      return rows;
    }
    if (_legacyExcelHeaders.every(header.contains)) {
      return _convertLegacyExcelRows(rows);
    }
  }
  return fallbackRows ?? const [];
}

bool _hasCanonicalHeaders(List<String> header) => const [
  'occurredAt',
  'type',
  'amount',
  'currencyCode',
].every(header.contains);

List<List<String>> _convertLegacyExcelRows(List<List<String>> rows) {
  final sourceHeader = rows.first.map((cell) => cell.trim()).toList();
  final converted = <List<String>>[CsvTransferService.headers];
  for (final cells in rows.skip(1)) {
    final source = <String, String>{
      for (var index = 0; index < sourceHeader.length; index++)
        sourceHeader[index]: index < cells.length ? cells[index].trim() : '',
    };
    if (source.values.every((value) => value.isEmpty)) {
      continue;
    }
    final isTransfer =
        source['类型'] == '转账' || source['类型'] == TransactionType.transfer.name;
    converted.add([
      source['日期'] ?? '',
      source['类型'] ?? '',
      source['状态'] ?? TransactionStatus.settled.name,
      source['金额'] ?? '',
      source['币种'] ?? '',
      source['分类ID'] ?? '',
      source['分类'] ?? '',
      isTransfer ? '' : (source['账户ID'] ?? ''),
      isTransfer ? '' : (source['账户'] ?? source['转出账户'] ?? ''),
      isTransfer ? (source['转出账户ID'] ?? '') : '',
      isTransfer ? (source['转出账户'] ?? '') : '',
      source['转入账户ID'] ?? '',
      source['转入账户'] ?? '',
      source['商家'] ?? '',
      source['备注'] ?? '',
    ]);
  }
  return converted;
}

String _excelCellText(CellValue? value) => switch (value) {
  null => '',
  DateCellValue() => value.asDateTimeLocal().toIso8601String(),
  DateTimeCellValue() => value.asDateTimeLocal().toIso8601String(),
  _ => value.toString(),
};
