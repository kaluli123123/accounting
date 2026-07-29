import 'package:flutter/material.dart';

/// Web 端首次使用 PaddleOCR.js 前的下载确认；同一次 App 会话内只问一次。
class WebOcrConsent {
  WebOcrConsent._();

  static bool _consented = false;

  static Future<bool> ensure(BuildContext context) async {
    if (_consented) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('需要下载识别模型'),
        content: const Text(
          'Web 端识别使用 PaddleOCR.js，首次使用需下载模型文件，体积较大且速度较慢，是否继续？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('继续下载'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _consented = true;
      return true;
    }
    return false;
  }
}
