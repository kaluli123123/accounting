import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../firebase/firebase_runtime.dart';

enum ReceiptField { amount, currency, merchant, date, category }

/// 图片或 PDF 识别出的表单预填值；低置信度字段由 UI 明确提示用户复核。
class ReceiptExtractionResult {
  const ReceiptExtractionResult({
    this.amount,
    this.currencyCode,
    this.merchant,
    this.occurredAt,
    this.categoryName,
    this.note,
    required this.confidence,
  });

  final double? amount;
  final String? currencyCode;
  final String? merchant;
  final DateTime? occurredAt;
  final String? categoryName;
  final String? note;
  final Map<ReceiptField, double> confidence;

  Set<ReceiptField> get lowConfidenceFields => {
    for (final entry in confidence.entries)
      if (entry.value < 0.7) entry.key,
  };

  /// 序列化原始候选值和置信度，随交易附件保存，和用户最终确认值分开留痕。
  String toJsonString() => jsonEncode({
    'amount': amount,
    'currencyCode': currencyCode,
    'merchant': merchant,
    'occurredAt': occurredAt?.toIso8601String(),
    'categoryName': categoryName,
    'note': note,
    'confidence': {
      for (final entry in confidence.entries) entry.key.name: entry.value,
    },
  });
}

/// 使用 Firebase AI Logic 把图片/PDF 转成结构化预填值；绝不直接写交易。
class ReceiptExtractionService {
  const ReceiptExtractionService();

  static final Schema _responseSchema = Schema.object(
    properties: {
      'amount': Schema.number(nullable: true, minimum: 0),
      'currencyCode': Schema.string(nullable: true),
      'merchant': Schema.string(nullable: true),
      'occurredAt': Schema.string(nullable: true, format: 'date'),
      'categoryName': Schema.string(nullable: true),
      'note': Schema.string(nullable: true),
      'amountConfidence': Schema.number(minimum: 0, maximum: 1),
      'currencyConfidence': Schema.number(minimum: 0, maximum: 1),
      'merchantConfidence': Schema.number(minimum: 0, maximum: 1),
      'dateConfidence': Schema.number(minimum: 0, maximum: 1),
      'categoryConfidence': Schema.number(minimum: 0, maximum: 1),
    },
    optionalProperties: [
      'amount',
      'currencyCode',
      'merchant',
      'occurredAt',
      'categoryName',
      'note',
    ],
  );

  /// 调用 Gemini 识别一份凭证并严格解析 JSON；调用方只把结果填入表单。
  Future<ReceiptExtractionResult> extract({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    FirebaseRuntime.requireAvailable();
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'must not be empty');
    }
    if (!mimeType.startsWith('image/') && mimeType != 'application/pdf') {
      throw ArgumentError.value(
        mimeType,
        'mimeType',
        'must be an image or PDF',
      );
    }

    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.1-flash-lite',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _responseSchema,
        temperature: 0,
      ),
    );
    final response = await model.generateContent([
      Content.multi([
        const TextPart(
          'Extract transaction fields from this receipt, invoice, screenshot, '
          'or statement. Do not guess unreadable values. Use an ISO 4217 '
          'currency code and YYYY-MM-DD date. Return only the requested JSON. '
          'Confidence values must be between 0 and 1.',
        ),
        InlineDataPart(mimeType, bytes),
      ]),
    ]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Firebase AI returned no structured data');
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Firebase AI response must be an object');
    }

    final amount = _optionalDouble(decoded, 'amount');
    if (amount != null && (!amount.isFinite || amount <= 0)) {
      throw const FormatException('Extracted amount must be positive');
    }
    final currencyCode = _optionalText(decoded, 'currencyCode')?.toUpperCase();
    final dateText = _optionalText(decoded, 'occurredAt');
    final occurredAt = dateText == null ? null : DateTime.tryParse(dateText);
    return ReceiptExtractionResult(
      amount: amount,
      currencyCode: currencyCode,
      merchant: _optionalText(decoded, 'merchant'),
      occurredAt: occurredAt,
      categoryName: _optionalText(decoded, 'categoryName'),
      note: _optionalText(decoded, 'note'),
      confidence: {
        ReceiptField.amount: _confidence(decoded, 'amountConfidence'),
        ReceiptField.currency: _confidence(decoded, 'currencyConfidence'),
        ReceiptField.merchant: _confidence(decoded, 'merchantConfidence'),
        ReceiptField.date: _confidence(decoded, 'dateConfidence'),
        ReceiptField.category: _confidence(decoded, 'categoryConfidence'),
      },
    );
  }
}

String? _optionalText(Map<String, Object?> value, String key) {
  final field = value[key];
  if (field == null) return null;
  if (field is! String) {
    throw FormatException('$key must be a string or null');
  }
  final trimmed = field.trim();
  return trimmed.isEmpty ? null : trimmed;
}

double? _optionalDouble(Map<String, Object?> value, String key) {
  final field = value[key];
  if (field == null) return null;
  if (field is! num) {
    throw FormatException('$key must be a number or null');
  }
  return field.toDouble();
}

double _confidence(Map<String, Object?> value, String key) {
  final field = value[key];
  if (field is! num) {
    throw FormatException('$key must be a number');
  }
  return field.toDouble().clamp(0.0, 1.0).toDouble();
}
