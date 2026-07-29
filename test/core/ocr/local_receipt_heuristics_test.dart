import 'package:flutter_test/flutter_test.dart';

import 'package:accounting/core/categories/domain/category.dart';
import 'package:accounting/core/ocr/local_receipt_heuristics.dart';
import 'package:accounting/core/ocr/receipt_extraction_service.dart';
import 'package:accounting/l10n/app_localizations_zh.dart';

void main() {
  final l10n = AppLocalizationsZh();
  final categories = [
    const Category(id: 'c1', name: '餐饮', subcategories: []),
    const Category(id: 'c2', name: '交通', subcategories: []),
  ];

  group('extractReceiptFieldsLocally', () {
    test('从收据文本猜出金额、日期、商家首行与匹配到的分类，且全部标为低置信度', () {
      const text = '星巴克咖啡\n2026-07-20\n小计 32.00\n合计 45.50\n餐饮消费';

      final result = extractReceiptFieldsLocally(text, categories, l10n);

      expect(result.amount, 45.50);
      expect(result.occurredAt, DateTime(2026, 7, 20));
      expect(result.merchant, '星巴克咖啡');
      expect(result.categoryName, '餐饮');
      expect(result.lowConfidenceFields, {
        ReceiptField.amount,
        ReceiptField.date,
        ReceiptField.merchant,
        ReceiptField.category,
      });
    });

    test('识别不出任何有效字段时返回空结果', () {
      final result = extractReceiptFieldsLocally('', categories, l10n);

      expect(result.amount, isNull);
      expect(result.occurredAt, isNull);
      expect(result.merchant, isNull);
      expect(result.categoryName, isNull);
      expect(result.confidence, isEmpty);
    });
  });
}
