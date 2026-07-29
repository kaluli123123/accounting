import 'package:flutter/services.dart';

const _channel = MethodChannel('accounting/text_recognition');

/// iOS 实现见 ios/Runner/AppDelegate.swift（Vision），Android 见 MainActivity.kt（ML Kit）。
Future<String> recognizeTextPlatform(Uint8List bytes) async {
  final text = await _channel.invokeMethod<String>('recognizeText', bytes);
  return text ?? '';
}
