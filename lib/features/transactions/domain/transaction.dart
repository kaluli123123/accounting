/// 交易类型。这次只覆盖 `entry_sheet.dart` 现有 3 个 tab(支出/收入/转账)
/// 对应的语义，外加余额调整的只读记录类型；docs/architecture.md 第 4 节的
/// `refund`/`creditCardPayment`/`installment`/`loan`/`fee` 属于 P1/P2，
/// 本次不实现。
enum TransactionType { expense, income, transfer, balanceAdjustment }

/// 交易流水领域实体。支出/收入用 `accountId`，转账用
/// `fromAccountId`+`toAccountId`(`accountId` 留空)；`categoryId` 只在
/// 支出/收入时有值。金额统一用 `double`(元)，不引入 minor-unit 整数化。
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.occurredAt,
    this.categoryId,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.merchant,
    this.note,
    this.importBatchId,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final DateTime occurredAt;
  final String? categoryId;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;

  /// 导入批次标签；手动记账为空，CSV/Excel 导入记录同批次共享一个值。
  final String? importBatchId;
}

/// 尚未持久化的交易输入，供 CSV/Excel 导入预览确认后批量提交。
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.occurredAt,
    this.categoryId,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.merchant,
    this.note,
  });

  final TransactionType type;
  final double amount;
  final String currencyCode;
  final DateTime occurredAt;
  final String? categoryId;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;
}

/// 打开记账表单时使用的预填数据；模板只填入这些字段，不会绕过人工确认。
class TransactionPrefill {
  const TransactionPrefill({
    required this.type,
    required this.amount,
    required this.currencyCode,
    this.categoryId,
    this.categoryLabel,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.merchant,
    this.note,
  });

  final TransactionType type;
  final double amount;
  final String currencyCode;
  final String? categoryId;
  final String? categoryLabel;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;
}

/// 一次可回滚导入的摘要；批次内所有交易共享 [id]。
class ImportBatch {
  const ImportBatch({
    required this.id,
    required this.importedAt,
    required this.transactionCount,
  });

  final String id;
  final DateTime importedAt;
  final int transactionCount;
}
