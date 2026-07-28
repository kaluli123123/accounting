import '../../transactions/domain/transaction.dart';

/// 可重复使用的记账预填模板；使用时仍需用户在记账表单中确认并保存。
class TransactionTemplate {
  const TransactionTemplate({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.isActive,
    this.categoryId,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.merchant,
    this.note,
  });

  final String id;
  final String name;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final String? categoryId;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;
  final bool isActive;
}

/// 创建或编辑模板时使用的未持久化输入。
class TransactionTemplateDraft {
  const TransactionTemplateDraft({
    required this.name,
    required this.type,
    required this.amount,
    required this.currencyCode,
    this.categoryId,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.merchant,
    this.note,
  });

  final String name;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final String? categoryId;
  final String? accountId;
  final String? fromAccountId;
  final String? toAccountId;
  final String? merchant;
  final String? note;
}
