// 临时 OCR 测试用：首次调用才动态下载 PaddleOCR.js（体积较大），之后本次会话复用。
window.accountingOcr = {
  _ocrPromise: null,
  recognize: async function (bytes) {
    if (!window.accountingOcr._ocrPromise) {
      window.accountingOcr._ocrPromise = import(
        'https://cdn.jsdelivr.net/npm/@paddleocr/paddleocr-js/+esm'
      ).then(function (mod) {
        return mod.PaddleOCR.create({ lang: 'ch', ocrVersion: 'PP-OCRv5' });
      });
    }
    const ocr = await window.accountingOcr._ocrPromise;
    const blob = new Blob([bytes]);
    const [result] = await ocr.predict(blob);
    return result.items.map(function (item) { return item.text; }).join('\n');
  },
};
