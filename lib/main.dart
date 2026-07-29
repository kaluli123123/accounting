import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app/app.dart';
import 'core/di/service_locator.dart';
import 'core/firebase/firebase_runtime.dart';
import 'core/wechat/wechat_runtime.dart';

/// 等到设备报告有效屏幕尺寸、装配依赖后启动应用。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenUtil.ensureScreenSize();
  pdfrxFlutterInitialize();
  await FirebaseRuntime.initializeIfConfigured();
  await WeChatRuntime.initializeIfConfigured();
  setupServiceLocator();
  runApp(const ProviderScope(child: App()));
}
