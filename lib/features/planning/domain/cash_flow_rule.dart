import '../../transactions/domain/transaction.dart';

/// 现金流计划频率；`once` 用于保险、旅行等不规则单次支出。
enum CashFlowFrequency { once, weekly, monthly, yearly }

/// 仅用于预测的周期/单次现金流规则，不会自动生成正式交易。
class CashFlowRule {
  const CashFlowRule({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.accountId,
    required this.categoryId,
    required this.frequency,
    required this.startDate,
    required this.isActive,
    this.merchant,
    this.note,
  });

  final String id;
  final String name;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final String accountId;
  final String categoryId;
  final CashFlowFrequency frequency;
  final DateTime startDate;
  final bool isActive;
  final String? merchant;
  final String? note;
}

/// 创建或编辑现金流规则时使用的未持久化输入。
class CashFlowRuleDraft {
  const CashFlowRuleDraft({
    required this.name,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.accountId,
    required this.categoryId,
    required this.frequency,
    required this.startDate,
    this.merchant,
    this.note,
  });

  final String name;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final String accountId;
  final String categoryId;
  final CashFlowFrequency frequency;
  final DateTime startDate;
  final String? merchant;
  final String? note;
}
