import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

/// 把 PDF 首页渲染成 PNG 图片字节，交给 TextRecognitionService 识别。
/// 只渲染第一页；多页 PDF 的其余页面不在这次临时测试范围内。
class PdfRenderService {
  const PdfRenderService();

  Future<Uint8List> renderFirstPageAsPng(Uint8List pdfBytes) async {
    final document = await PdfDocument.openData(pdfBytes);
    try {
      final page = document.pages.first;
      final pdfImage = await page.render(
        fullWidth: page.width * 200 / 72,
        fullHeight: page.height * 200 / 72,
      );
      if (pdfImage == null) {
        throw StateError('PDF page render failed');
      }
      try {
        final image = await _decodeBgra(
          pdfImage.pixels,
          pdfImage.width,
          pdfImage.height,
        );
        final byteData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        return byteData!.buffer.asUint8List();
      } finally {
        pdfImage.dispose();
      }
    } finally {
      await document.dispose();
    }
  }

  Future<ui.Image> _decodeBgra(Uint8List pixels, int width, int height) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      width,
      height,
      ui.PixelFormat.bgra8888,
      completer.complete,
    );
    return completer.future;
  }
}
