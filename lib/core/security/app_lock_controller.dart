import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_lock_controller.g.dart';

const _appLockEnabledKey = 'security.app_lock_enabled';

enum AppLockResult { success, cancelled, unavailable, failed }

/// App 本地锁状态；锁屏只保护界面访问，不修改或删除任何账本数据。
class AppLockState {
  const AppLockState({
    required this.isSupported,
    required this.isEnabled,
    required this.isLocked,
    this.isAuthenticating = false,
  });

  final bool isSupported;
  final bool isEnabled;
  final bool isLocked;
  final bool isAuthenticating;

  AppLockState copyWith({
    bool? isSupported,
    bool? isEnabled,
    bool? isLocked,
    bool? isAuthenticating,
  }) {
    return AppLockState(
      isSupported: isSupported ?? this.isSupported,
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
    );
  }
}

/// 持久化生物识别锁开关，并在 App 真正进入后台时立即锁定。
///
/// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
/// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。
@Riverpod(keepAlive: true)
class AppLockController extends _$AppLockController {
  final LocalAuthentication _authentication = LocalAuthentication();
  AppLifecycleListener? _lifecycleListener;
  bool _authenticationInProgress = false;

  @override
  Future<AppLockState> build() async {
    final isSupported = !kIsWeb && await _authentication.isDeviceSupported();
    final preferences = await SharedPreferences.getInstance();
    final isEnabled =
        isSupported && (preferences.getBool(_appLockEnabledKey) ?? false);

    _lifecycleListener = AppLifecycleListener(onPause: _lockOnPause);
    ref.onDispose(() {
      _lifecycleListener?.dispose();
      unawaited(_authentication.stopAuthentication());
    });

    return AppLockState(
      isSupported: isSupported,
      isEnabled: isEnabled,
      isLocked: isEnabled,
    );
  }

  /// 启用时先验证当前设备凭据；关闭时立即解除锁定并持久化设置。
  Future<AppLockResult> setEnabled(
    bool enabled, {
    required String localizedReason,
  }) async {
    final current = state.value;
    if (current == null || !current.isSupported) {
      return AppLockResult.unavailable;
    }
    if (!enabled) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_appLockEnabledKey, false);
      state = AsyncData(
        current.copyWith(
          isEnabled: false,
          isLocked: false,
          isAuthenticating: false,
        ),
      );
      return AppLockResult.success;
    }

    final result = await _authenticate(localizedReason);
    if (result != AppLockResult.success) {
      return result;
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_appLockEnabledKey, true);
    state = AsyncData(
      (state.value ?? current).copyWith(
        isEnabled: true,
        isLocked: false,
        isAuthenticating: false,
      ),
    );
    return AppLockResult.success;
  }

  /// 使用系统生物识别或设备 PIN/密码解锁当前 App 会话。
  Future<AppLockResult> unlock(String localizedReason) async {
    final current = state.value;
    if (current == null || !current.isSupported) {
      return AppLockResult.unavailable;
    }
    final result = await _authenticate(localizedReason);
    if (result == AppLockResult.success) {
      state = AsyncData(
        (state.value ?? current).copyWith(
          isLocked: false,
          isAuthenticating: false,
        ),
      );
    }
    return result;
  }

  void _lockOnPause() {
    if (_authenticationInProgress) {
      return;
    }
    final current = state.value;
    if (current == null || !current.isEnabled || current.isLocked) {
      return;
    }
    state = AsyncData(current.copyWith(isLocked: true));
  }

  Future<AppLockResult> _authenticate(String localizedReason) async {
    final current = state.value;
    if (current == null || _authenticationInProgress) {
      return AppLockResult.failed;
    }
    _authenticationInProgress = true;
    state = AsyncData(current.copyWith(isAuthenticating: true));
    try {
      final authenticated = await _authentication.authenticate(
        localizedReason: localizedReason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: true,
      );
      return authenticated ? AppLockResult.success : AppLockResult.cancelled;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noCredentialsSet => AppLockResult.unavailable,
        _ => AppLockResult.failed,
      };
    } finally {
      _authenticationInProgress = false;
      final latest = state.value;
      if (latest != null && latest.isAuthenticating) {
        state = AsyncData(latest.copyWith(isAuthenticating: false));
      }
    }
  }
}
