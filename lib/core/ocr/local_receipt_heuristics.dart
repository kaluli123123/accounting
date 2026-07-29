import '../categories/category_display_name.dart';
import '../categories/domain/category.dart';
import '../../l10n/app_localizations.dart';
import 'receipt_extraction_service.dart';

final _amountPattern = RegExp(r'\d+\.\d{2}');
final _datePattern = RegExp(r'(20\d{2})[-/年](\d{1,2})[-/月](\d{1,2})');

/// 从本地 OCR 纯文字里用简单规则猜金额/币种/日期/商家/分类；每个猜中的字段
/// 置信度都标低于人工确认阈值，提示用户保存前逐项复核。
/// ponytail: 金额取文本里最大的两位小数数字、商家取首行，是粗糙启发式；
/// 误判多的话再按"合计/总计"关键词邻近取值升级。
ReceiptExtractionResult extractReceiptFieldsLocally(
  String text,
  List<Category> categories,
  AppLocalizations l10n,
) {
  final confidence = <ReceiptField, double>{};

  double? amount;
  final amounts = _amountPattern
      .allMatches(text)
      .map((match) => double.parse(match.group(0)!))
      .where((value) => value > 0)
      .toList();
  if (amounts.isNotEmpty) {
    amount = amounts.reduce((a, b) => a > b ? a : b);
    confidence[ReceiptField.amount] = 0.4;
  }

  String? currencyCode;
  if (text.contains('¥') || text.contains('元')) {
    currencyCode = 'CNY';
    confidence[ReceiptField.currency] = 0.4;
  } else if (text.contains('\$')) {
    currencyCode = 'USD';
    confidence[ReceiptField.currency] = 0.4;
  } else if (text.contains('€')) {
    currencyCode = 'EUR';
    confidence[ReceiptField.currency] = 0.4;
  }

  DateTime? occurredAt;
  final dateMatch = _datePattern.firstMatch(text);
  if (dateMatch != null) {
    final month = int.parse(dateMatch.group(2)!);
    final day = int.parse(dateMatch.group(3)!);
    if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
      occurredAt = DateTime(int.parse(dateMatch.group(1)!), month, day);
      confidence[ReceiptField.date] = 0.4;
    }
  }

  String? merchant;
  final firstLine = text
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  if (firstLine.isNotEmpty) {
    merchant = firstLine;
    confidence[ReceiptField.merchant] = 0.4;
  }

  String? categoryName;
  for (final category in categories) {
    final displayName = categoryDisplayName(l10n, category);
    if (text.contains(displayName) || text.contains(category.name)) {
      categoryName = category.name;
      confidence[ReceiptField.category] = 0.4;
      break;
    }
  }

  return ReceiptExtractionResult(
    amount: amount,
    currencyCode: currencyCode,
    merchant: merchant,
    occurredAt: occurredAt,
    categoryName: categoryName,
    confidence: confidence,
  );
}
