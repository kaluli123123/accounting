import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// 记录当前进程的 Firebase 初始化状态，让可选云能力在未配置项目时安全降级。
final class FirebaseRuntime {
  FirebaseRuntime._();

  static bool _isAvailable = false;
  static bool _isAppCheckAvailable = false;
  static Object? _initializationError;

  static bool get isAvailable => _isAvailable;
  static bool get isAppCheckAvailable => _isAppCheckAvailable;
  static Object? get initializationError => _initializationError;

  /// 尝试使用平台生成的 Firebase 配置初始化；未配置时保留本地功能并返回。
  static Future<void> initializeIfConfigured() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _isAvailable = true;
      _initializationError = null;
      if (!kIsWeb) {
        try {
          await FirebaseAppCheck.instance.activate(
            providerAndroid: kDebugMode
                ? const AndroidDebugProvider()
                : const AndroidPlayIntegrityProvider(),
            providerApple: kDebugMode
                ? const AppleDebugProvider()
                : const AppleAppAttestWithDeviceCheckFallbackProvider(),
          );
          _isAppCheckAvailable = true;
        } catch (error) {
          _isAppCheckAvailable = false;
          _initializationError = error;
        }
      }
    } catch (error) {
      _isAvailable = false;
      _isAppCheckAvailable = false;
      _initializationError = error;
    }
  }

  /// 云功能调用前的统一守卫，避免 SDK 抛出难以理解的默认应用错误。
  static void requireAvailable() {
    if (!_isAvailable) {
      throw StateError('Firebase is not configured for this application');
    }
  }
}
