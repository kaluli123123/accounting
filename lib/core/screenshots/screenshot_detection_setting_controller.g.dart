// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screenshot_detection_setting_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "回到 App 自动检测最新截图"这个功能的开关，持久化在本地键值存储里，
/// 重启 App 后保持用户上次的选择；默认开启。涉及主动读取相册，
/// 关闭后 [ScreenshotSuggestionController] 不会再请求权限或查询相册。

@ProviderFor(ScreenshotDetectionSettingController)
final screenshotDetectionSettingControllerProvider =
    ScreenshotDetectionSettingControllerProvider._();

/// "回到 App 自动检测最新截图"这个功能的开关，持久化在本地键值存储里，
/// 重启 App 后保持用户上次的选择；默认开启。涉及主动读取相册，
/// 关闭后 [ScreenshotSuggestionController] 不会再请求权限或查询相册。
final class ScreenshotDetectionSettingControllerProvider
    extends $AsyncNotifierProvider<ScreenshotDetectionSettingController, bool> {
  /// "回到 App 自动检测最新截图"这个功能的开关，持久化在本地键值存储里，
  /// 重启 App 后保持用户上次的选择；默认开启。涉及主动读取相册，
  /// 关闭后 [ScreenshotSuggestionController] 不会再请求权限或查询相册。
  ScreenshotDetectionSettingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenshotDetectionSettingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$screenshotDetectionSettingControllerHash();

  @$internal
  @override
  ScreenshotDetectionSettingController create() =>
      ScreenshotDetectionSettingController();
}

String _$screenshotDetectionSettingControllerHash() =>
    r'c36e33f5035a0ab316ad48c79fc723319d71355b';

/// "回到 App 自动检测最新截图"这个功能的开关，持久化在本地键值存储里，
/// 重启 App 后保持用户上次的选择；默认开启。涉及主动读取相册，
/// 关闭后 [ScreenshotSuggestionController] 不会再请求权限或查询相册。

abstract class _$ScreenshotDetectionSettingController
    extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
