import 'auth_session.dart';

/// Firebase 尚未配置，云端身份操作不可用；本地访客能力不受影响。
class CloudIdentityUnavailableException implements Exception {
  const CloudIdentityUnavailableException();
}

/// 待绑定凭据已经属于另一个 Firebase 用户，必须由用户明确处理账号合并。
class AuthAccountConflictException implements Exception {
  const AuthAccountConflictException({this.email, this.providerId});

  final String? email;
  final String? providerId;
}

/// 微信客户端配置缺失、SDK 注册失败或设备未安装微信。
class WeChatIdentityUnavailableException implements Exception {
  const WeChatIdentityUnavailableException();
}

/// 登录相关操作的抽象接口，纯 Dart，不 import Firebase/Riverpod。
/// `data/firebase_auth_repository.dart` 是唯一的具体实现，通过
/// `core/di/service_locator.dart` 注册，`application/auth_controller.dart`
/// 只依赖这个接口，不知道也不关心底下具体调的是 Firebase 还是别的。
abstract interface class AuthRepository {
  /// 读取当前已持久化的会话(App 启动时用)，没有登录过则返回 null。
  Future<AuthSession?> currentSession();

  Future<AuthSession> signInAsGuest();
  Future<AuthSession> signInAnonymously();
  Future<AuthSession> signInWithEmail(String email, String password);
  Future<AuthSession> signInWithGoogle();
  Future<AuthSession> signInWithApple();
  Future<AuthSession> signInWithFacebook();
  Future<AuthSession> signInWithX();
  Future<AuthSession> signInWithWeChat();
  Future<void> signOut();
}
