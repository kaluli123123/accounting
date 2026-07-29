import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/ocr/text_recognition_service.dart';
import '../../../core/ocr/web_ocr_consent.dart';

/// 临时测试页：验证 iOS Vision / Android ML Kit / Web PaddleOCR.js 的纯文字识别效果。
/// 只做原始文字展示，不解析金额/商家/日期等字段。
class OcrTestPage extends StatefulWidget {
  const OcrTestPage({super.key});

  @override
  State<OcrTestPage> createState() => _OcrTestPageState();
}

class _OcrTestPageState extends State<OcrTestPage> {
  static const _service = TextRecognitionService();

  bool _running = false;
  String? _resultText;
  Duration? _elapsed;
  String? _error;

  Future<void> _pickAndRecognize() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'image',
          extensions: const ['jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: const ['image/jpeg', 'image/png', 'image/webp'],
        ),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    if (kIsWeb) {
      final consented = await WebOcrConsent.ensure(context);
      if (!consented || !mounted) return;
    }

    setState(() {
      _running = true;
      _resultText = null;
      _error = null;
    });
    final stopwatch = Stopwatch()..start();
    try {
      final text = await _service.recognize(bytes);
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        _resultText = text;
        _elapsed = stopwatch.elapsed;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OCR 识别测试（临时）')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: _running ? null : _pickAndRecognize,
              child: const Text('选择图片/截图并识别'),
            ),
            const SizedBox(height: 16),
            if (_running) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                kIsWeb ? '首次使用需下载并初始化识别模型，请稍候...' : '识别中...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_error != null)
              Text(
                '识别失败：$_error',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_resultText != null) ...[
              Text('耗时：${_elapsed?.inMilliseconds ?? 0} ms'),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(
                    _resultText!.isEmpty ? '(未识别到文字)' : _resultText!,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
