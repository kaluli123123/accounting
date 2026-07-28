// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 持久化生物识别锁开关，并在 App 真正进入后台时立即锁定。
///
/// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
/// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。

@ProviderFor(AppLockController)
final appLockControllerProvider = AppLockControllerProvider._();

/// 持久化生物识别锁开关，并在 App 真正进入后台时立即锁定。
///
/// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
/// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。
final class AppLockControllerProvider
    extends $AsyncNotifierProvider<AppLockController, AppLockState> {
  /// 持久化生物识别锁开关，并在 App 真正进入后台时立即锁定。
  ///
  /// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
  /// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。
  AppLockControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockControllerHash();

  @$internal
  @override
  AppLockController create() => AppLockController();
}

String _$appLockControllerHash() => r'c944f9246bc79d1b30b1f891c4a9c6c651790858';

/// 持久化生物识别锁开关，并在 App 真正进入后台时立即锁定。
///
/// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
/// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。

abstract class _$AppLockController extends $AsyncNotifier<AppLockState> {
  FutureOr<AppLockState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AppLockState>, AppLockState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AppLockState>, AppLockState>,
              AsyncValue<AppLockState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
