import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'screenshot_detection_setting_controller.g.dart';

const _prefsKey = 'app.screenshot_detection_enabled';

/// "回到 App 自动检测最新截图"这个功能的开关，持久化在本地键值存储里，
/// 重启 App 后保持用户上次的选择；默认开启。涉及主动读取相册，
/// 关闭后 [ScreenshotSuggestionController] 不会再请求权限或查询相册。
@Riverpod(keepAlive: true)
class ScreenshotDetectionSettingController
    extends _$ScreenshotDetectionSettingController {
  @override
  Future<bool> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? true;
  }

  Future<void> setEnabled(bool enabled) async {
    state = AsyncData(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, enabled);
  }
}
