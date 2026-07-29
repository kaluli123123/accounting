import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/ocr/pdf_render_service.dart';
import '../../../core/ocr/text_recognition_service.dart';
import '../../../core/ocr/web_ocr_consent.dart';

/// 临时测试页：只接受 PDF，渲染首页后复用同一套 iOS Vision / Android ML Kit /
/// Web PaddleOCR.js 识别管线。只做原始文字展示。
class PdfTestPage extends StatefulWidget {
  const PdfTestPage({super.key});

  @override
  State<PdfTestPage> createState() => _PdfTestPageState();
}

class _PdfTestPageState extends State<PdfTestPage> {
  static const _pdfRenderer = PdfRenderService();
  static const _recognitionService = TextRecognitionService();

  bool _running = false;
  String? _resultText;
  Duration? _elapsed;
  String? _error;

  Future<void> _pickAndRecognize() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'pdf',
          extensions: const ['pdf'],
          mimeTypes: const ['application/pdf'],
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
      final pageImage = await _pdfRenderer.renderFirstPageAsPng(bytes);
      final text = await _recognitionService.recognize(pageImage);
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
      appBar: AppBar(title: const Text('PDF 导入测试（临时）')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: _running ? null : _pickAndRecognize,
              child: const Text('选择 PDF 并识别首页'),
            ),
            const SizedBox(height: 16),
            if (_running) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                kIsWeb ? '首次使用需下载并初始化识别模型，请稍候...' : '渲染并识别中...',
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
