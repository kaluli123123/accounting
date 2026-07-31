import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_lock_controller.g.dart';

const _appLockEnabledKey = 'security.app_lock_enabled';
const _appLockTimeoutSecondsKey = 'security.app_lock_timeout_seconds';

enum AppLockResult { success, cancelled, unavailable, failed }

/// App 离开前台多久后需要重新验证；默认立即锁定以保持既有安全行为。
enum AppLockTimeout {
  immediately(Duration.zero),
  thirtySeconds(Duration(seconds: 30)),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5));

  const AppLockTimeout(this.duration);

  final Duration duration;
}

/// App 本地锁状态；锁屏只保护界面访问，不修改或删除任何账本数据。
class AppLockState {
  const AppLockState({
    required this.isSupported,
    required this.isEnabled,
    required this.isLocked,
    required this.timeout,
    this.isAuthenticating = false,
  });

  final bool isSupported;
  final bool isEnabled;
  final bool isLocked;
  final AppLockTimeout timeout;
  final bool isAuthenticating;

  AppLockState copyWith({
    bool? isSupported,
    bool? isEnabled,
    bool? isLocked,
    AppLockTimeout? timeout,
    bool? isAuthenticating,
  }) {
    return AppLockState(
      isSupported: isSupported ?? this.isSupported,
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
      timeout: timeout ?? this.timeout,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
    );
  }
}

/// 持久化生物识别锁开关与后台超时，并在超过用户设定时间后锁定。
///
/// 认证只在用户主动启用或点击解锁时触发，避免生命周期恢复时连续弹出
/// 系统认证框；系统认证失败时保持锁定，不泄露底层账本页面。
@Riverpod(keepAlive: true)
class AppLockController extends _$AppLockController {
  final LocalAuthentication _authentication = LocalAuthentication();
  AppLifecycleListener? _lifecycleListener;
  bool _authenticationInProgress = false;
  DateTime? _pausedAt;

  @override
  Future<AppLockState> build() async {
    final isSupported = !kIsWeb && await _authentication.isDeviceSupported();
    final preferences = await SharedPreferences.getInstance();
    final isEnabled =
        isSupported && (preferences.getBool(_appLockEnabledKey) ?? false);
    final storedTimeoutSeconds = preferences.getInt(_appLockTimeoutSecondsKey);
    final timeout = AppLockTimeout.values.firstWhere(
      (value) => value.duration.inSeconds == storedTimeoutSeconds,
      orElse: () => AppLockTimeout.immediately,
    );

    _lifecycleListener = AppLifecycleListener(
      onPause: _handlePause,
      onResume: _handleResume,
    );
    ref.onDispose(() {
      _lifecycleListener?.dispose();
      unawaited(_authentication.stopAuthentication());
    });

    return AppLockState(
      isSupported: isSupported,
      isEnabled: isEnabled,
      isLocked: isEnabled,
      timeout: timeout,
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
      _pausedAt = null;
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

  /// 更新并持久化后台锁定等待时间；下一次离开 App 时立即采用新设置。
  Future<void> setTimeout(AppLockTimeout timeout) async {
    final current = state.value;
    if (current == null || current.timeout == timeout) {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      _appLockTimeoutSecondsKey,
      timeout.duration.inSeconds,
    );
    state = AsyncData(current.copyWith(timeout: timeout));
  }

  void _handlePause() {
    if (_authenticationInProgress) {
      return;
    }
    final current = state.value;
    if (current == null || !current.isEnabled || current.isLocked) {
      return;
    }
    _pausedAt = DateTime.now();
    if (current.timeout == AppLockTimeout.immediately) {
      state = AsyncData(current.copyWith(isLocked: true));
    }
  }

  void _handleResume() {
    if (_authenticationInProgress) {
      return;
    }
    final pausedAt = _pausedAt;
    _pausedAt = null;
    final current = state.value;
    if (pausedAt == null ||
        current == null ||
        !current.isEnabled ||
        current.isLocked) {
      return;
    }
    if (DateTime.now().difference(pausedAt) >= current.timeout.duration) {
      state = AsyncData(current.copyWith(isLocked: true));
    }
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
