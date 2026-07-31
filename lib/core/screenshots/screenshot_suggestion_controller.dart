import 'package:flutter/widgets.dart';
import 'package:photo_manager/photo_manager.dart' show PermissionStateExt;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'latest_screenshot_gateway.dart';
import 'screenshot_detection_setting_controller.dart';
import 'screenshot_suggestion.dart';

part 'screenshot_suggestion_controller.g.dart';

/// 监听 App 真正从后台恢复的时刻，判断"切后台期间是否新产生了一张截图"，
/// 命中则把它暴露成响应式状态，驱动 [AppShell] 上的全局悬浮提示卡片。
///
/// 只在 [AppLifecycleListener.onPause]（真正切到后台）记录时间戳，
/// `onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，
/// 避免和相册权限系统弹窗产生误判循环，导致提示反复弹出。
@Riverpod(keepAlive: true)
class ScreenshotSuggestionController extends _$ScreenshotSuggestionController {
  final _gateway = const LatestScreenshotGateway();
  AppLifecycleListener? _listener;
  DateTime? _pausedAt;
  // SHORTCUT: 只存内存，完全杀掉 App 重新启动后同一张截图可能再提示一次。
  // 如果用户反馈重复提示很烦，需要把它落盘到 SharedPreferences。
  String? _lastHandledId;

  @override
  ScreenshotSuggestion? build() {
    _listener = AppLifecycleListener(
      onPause: () {
        _pausedAt = DateTime.now();
      },
      onResume: _handleResume,
    );
    ref.onDispose(() => _listener?.dispose());
    return null;
  }

  Future<void> _handleResume() async {
    // 本次会话还没真正切过后台（例如刚登录后的首次构建），没有基准时间点
    // 可比较，直接跳过；避免把"安装应用之前就存在的旧截图"误判成新截图。
    final pausedAt = _pausedAt;
    if (pausedAt == null) return;

    final detectionEnabled = await ref.read(
      screenshotDetectionSettingControllerProvider.future,
    );
    if (!detectionEnabled) return;

    final permission = await _gateway.requestAccess();
    if (!permission.hasAccess) return;

    final suggestion = await _gateway.fetchLatestScreenshot();
    if (suggestion == null) return;
    // `AssetEntity.createDateSecond` 只有整秒精度，而 `pausedAt` 精确到毫秒；
    // 切后台和截图发生在同一秒内时，直接比较会把刚产生的新截图误判成
    // "早于切后台时间"的旧图（截图时间向下取整到整秒后小于 pausedAt 的毫秒部分）。
    // 用 1 秒宽限把 pausedAt 也向下取整到可能的最早整秒边界再比较。
    final pausedAtFloor = pausedAt.subtract(const Duration(seconds: 1));
    if (suggestion.createdAt.isBefore(pausedAtFloor)) return;
    // 同一张截图已经被用户处理过（使用或关闭），不重复弹出。
    if (suggestion.assetId == _lastHandledId) return;

    state = suggestion;
  }

  /// 用户点击"使用"：记住这张截图已处理，清空建议状态。
  void useSuggestion() {
    _lastHandledId = state?.assetId;
    state = null;
  }

  /// 用户点击关闭：同样记住这张截图已处理，清空建议状态。
  void dismissSuggestion() {
    _lastHandledId = state?.assetId;
    state = null;
  }
}
