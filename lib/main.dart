import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/di/service_locator.dart';

void main() {
  // Firebase.initializeApp() 有意留空：需要先运行 `flutterfire configure`
  // 生成 firebase_options.dart，这一步需要你登录 Firebase CLI 后手动执行，
  // 见 docs/architecture.md 的"待确认事项"。
  setupServiceLocator();
  runApp(const ProviderScope(child: App()));
}
