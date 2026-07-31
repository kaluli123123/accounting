import 'package:drift/wasm.dart';

/// 在独立 Web Worker 中托管 SQLite，避免数据库工作阻塞 Flutter UI。
void main() => WasmDatabase.workerMainForOpen();
