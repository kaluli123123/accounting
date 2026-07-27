// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 登录状态与各渠道登录动作的 UI 侧编排层。所有实际逻辑都在注入的
/// [AuthRepository] 里（通过 get_it 解析），这一层只负责把结果塞进
/// Riverpod 的响应式状态，不自己关心 Firebase/SharedPreferences 细节。

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// 登录状态与各渠道登录动作的 UI 侧编排层。所有实际逻辑都在注入的
/// [AuthRepository] 里（通过 get_it 解析），这一层只负责把结果塞进
/// Riverpod 的响应式状态，不自己关心 Firebase/SharedPreferences 细节。
final class AuthControllerProvider
    extends $AsyncNotifierProvider<AuthController, AuthSession?> {
  /// 登录状态与各渠道登录动作的 UI 侧编排层。所有实际逻辑都在注入的
  /// [AuthRepository] 里（通过 get_it 解析），这一层只负责把结果塞进
  /// Riverpod 的响应式状态，不自己关心 Firebase/SharedPreferences 细节。
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();
}

String _$authControllerHash() => r'd2c835ce24270f3b28f1fe1b70bde4c2ea2dd91b';

/// 登录状态与各渠道登录动作的 UI 侧编排层。所有实际逻辑都在注入的
/// [AuthRepository] 里（通过 get_it 解析），这一层只负责把结果塞进
/// Riverpod 的响应式状态，不自己关心 Firebase/SharedPreferences 细节。

abstract class _$AuthController extends $AsyncNotifier<AuthSession?> {
  FutureOr<AuthSession?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AuthSession?>, AuthSession?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AuthSession?>, AuthSession?>,
              AsyncValue<AuthSession?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
