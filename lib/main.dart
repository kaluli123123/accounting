import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app/app.dart';
import 'core/di/service_locator.dart';

/// 等到设备报告有效屏幕尺寸、装配依赖后启动应用。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenUtil.ensureScreenSize();
  // Firebase.initializeApp() 有意留空：需要先运行 `flutterfire configure`
  // 生成 firebase_options.dart，这一步需要你登录 Firebase CLI 后手动执行，
  // 见 docs/architecture.md 的"待确认事项"。
  setupServiceLocator();
  runApp(const ProviderScope(child: App()));
}
