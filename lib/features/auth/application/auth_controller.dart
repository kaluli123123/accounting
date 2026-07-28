import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_session.dart';

part 'auth_controller.g.dart';

/// 登录状态与各渠道登录动作的 UI 侧编排层。所有实际逻辑都在注入的
/// [AuthRepository] 里（通过 get_it 解析），这一层只负责把结果塞进
/// Riverpod 的响应式状态，不自己关心 Firebase/SharedPreferences 细节。
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  AuthRepository get _repository => getIt<AuthRepository>();

  @override
  Future<AuthSession?> build() => _repository.currentSession();

  Future<void> signInAsGuest() async {
    state = AsyncData(await _repository.signInAsGuest());
  }

  Future<void> signInAnonymously() async {
    state = AsyncData(await _repository.signInAnonymously());
  }

  /// 为纯本地访客创建 Firebase 匿名 UID，并标记本地账本等待首次上传。
  Future<void> enableCloudIdentity() => signInAnonymously();

  Future<void> signInWithEmail(String email, String password) async {
    state = AsyncData(await _repository.signInWithEmail(email, password));
  }

  Future<void> signInWithGoogle() async {
    state = AsyncData(await _repository.signInWithGoogle());
  }

  Future<void> signInWithApple() async {
    state = AsyncData(await _repository.signInWithApple());
  }

  Future<void> signInWithFacebook() async {
    state = AsyncData(await _repository.signInWithFacebook());
  }

  Future<void> signInWithX() async {
    state = AsyncData(await _repository.signInWithX());
  }

  Future<void> signInWithWeChat() async {
    state = AsyncData(await _repository.signInWithWeChat());
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = const AsyncData(null);
  }
}
