import 'dart:typed_data';

/// 单个本地附件上限，避免把超大图片或 PDF 直接写进移动端数据库。
const maxTransactionAttachmentBytes = 20 * 1024 * 1024;

/// 当前确认的本地交易类型：支出、收入、转账，以及只读的余额调整审计。
/// 信用卡还款按"资产账户转入信用卡负债账户"的转账表达，不另建重复类型。
enum TransactionType { expense, income, transfer, balanceAdjustment }

/// 交易状态与类型正交；待处理交易保留在流水中，但不影响余额、预算或正式报表。
enum TransactionStatus { pending, settled }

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
    this.status = TransactionStatus.settled,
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
  final TransactionStatus status;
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
    this.status = TransactionStatus.settled,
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
  final TransactionStatus status;
  final String? categoryId;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;
}

/// 尚未持久化的交易附件；图片或 PDF 只作为用户确认后的交易凭证保存。
class TransactionAttachmentDraft {
  const TransactionAttachmentDraft({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
    this.ocrCandidateJson,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;
  final String? ocrCandidateJson;
}

/// 已持久化的交易附件。
class TransactionAttachment {
  const TransactionAttachment({
    required this.id,
    required this.transactionId,
    required this.fileName,
    required this.mimeType,
    required this.bytes,
    required this.createdAt,
    this.ocrCandidateJson,
  });

  final String id;
  final String transactionId;
  final String fileName;
  final String mimeType;
  final Uint8List bytes;
  final DateTime createdAt;
  final String? ocrCandidateJson;
}

/// 打开记账表单时使用的预填数据；模板只填入这些字段，不会绕过人工确认。
class TransactionPrefill {
  const TransactionPrefill({
    required this.type,
    required this.amount,
    required this.currencyCode,
    this.occurredAt,
    this.status = TransactionStatus.settled,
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
  final DateTime? occurredAt;
  final TransactionStatus status;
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
