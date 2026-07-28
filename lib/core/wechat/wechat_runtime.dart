import 'package:flutter/foundation.dart';
import 'package:fluwx/fluwx.dart';

/// 微信 SDK 的进程级注册状态。AppID 与 iOS Universal Link 只允许通过
/// `--dart-define` 注入，未配置时微信能力关闭且不影响其他本地功能。
final class WeChatRuntime {
  WeChatRuntime._();

  static const appId = String.fromEnvironment('WECHAT_APP_ID');
  static const universalLink = String.fromEnvironment('WECHAT_UNIVERSAL_LINK');

  static final Fluwx _client = Fluwx();
  static bool _isRegistered = false;
  static Object? _initializationError;

  static Fluwx get client => _client;
  static bool get isRegistered => _isRegistered;
  static Object? get initializationError => _initializationError;

  static bool get isConfigured {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS) ||
        appId.isEmpty) {
      return false;
    }
    return defaultTargetPlatform != TargetPlatform.iOS ||
        universalLink.isNotEmpty;
  }

  /// 在 Flutter binding 就绪后注册微信 SDK；缺少外部配置或注册失败只记录
  /// 能力状态，不阻塞应用启动、系统分享或本地记账。
  static Future<void> initializeIfConfigured() async {
    if (!isConfigured) return;
    try {
      _isRegistered = await _client.registerApi(
        appId: appId,
        universalLink: universalLink.isEmpty ? null : universalLink,
      );
      _initializationError = _isRegistered
          ? null
          : StateError('WeChat SDK registration was rejected');
    } catch (error) {
      _isRegistered = false;
      _initializationError = error;
    }
  }
}
