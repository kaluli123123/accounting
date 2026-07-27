import 'auth_session.dart';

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
