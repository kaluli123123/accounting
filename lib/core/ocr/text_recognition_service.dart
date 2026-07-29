import 'dart:typed_data';

import 'text_recognition_web.dart'
    if (dart.library.io) 'text_recognition_io.dart'
    as platform;

/// 纯文字识别：iOS 走 Apple Vision，Android 走 Google ML Kit，Web 走 PaddleOCR.js。
/// 只返回识别出的原始文字，不解析金额/商家/日期等结构化字段。
class TextRecognitionService {
  const TextRecognitionService();

  Future<String> recognize(Uint8List bytes) {
    return platform.recognizeTextPlatform(bytes);
  }
}
