import 'dart:js_interop';
import 'dart:typed_data';

// JS 桥接见 web/ocr_bridge.js：动态加载 PaddleOCR.js 并做纯文字识别。
@JS('accountingOcr.recognize')
external JSPromise<JSString> _recognize(JSUint8Array bytes);

Future<String> recognizeTextPlatform(Uint8List bytes) async {
  final result = await _recognize(bytes.toJS).toDart;
  return result.toDart;
}
