// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screenshot_suggestion_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 监听 App 真正从后台恢复的时刻，判断"切后台期间是否新产生了一张截图"，
/// 命中则把它暴露成响应式状态，驱动 [AppShell] 上的全局悬浮提示卡片。
///
/// 只在 [AppLifecycleListener.onPause]（真正切到后台）记录时间戳，
/// `onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，
/// 避免和相册权限系统弹窗产生误判循环，导致提示反复弹出。

@ProviderFor(ScreenshotSuggestionController)
final screenshotSuggestionControllerProvider =
    ScreenshotSuggestionControllerProvider._();

/// 监听 App 真正从后台恢复的时刻，判断"切后台期间是否新产生了一张截图"，
/// 命中则把它暴露成响应式状态，驱动 [AppShell] 上的全局悬浮提示卡片。
///
/// 只在 [AppLifecycleListener.onPause]（真正切到后台）记录时间戳，
/// `onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，
/// 避免和相册权限系统弹窗产生误判循环，导致提示反复弹出。
final class ScreenshotSuggestionControllerProvider
    extends
        $NotifierProvider<
          ScreenshotSuggestionController,
          ScreenshotSuggestion?
        > {
  /// 监听 App 真正从后台恢复的时刻，判断"切后台期间是否新产生了一张截图"，
  /// 命中则把它暴露成响应式状态，驱动 [AppShell] 上的全局悬浮提示卡片。
  ///
  /// 只在 [AppLifecycleListener.onPause]（真正切到后台）记录时间戳，
  /// `onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，
  /// 避免和相册权限系统弹窗产生误判循环，导致提示反复弹出。
  ScreenshotSuggestionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenshotSuggestionControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenshotSuggestionControllerHash();

  @$internal
  @override
  ScreenshotSuggestionController create() => ScreenshotSuggestionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScreenshotSuggestion? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScreenshotSuggestion?>(value),
    );
  }
}

String _$screenshotSuggestionControllerHash() =>
    r'7042cc8ae83f4a5054aa37279697baeb4ee99152';

/// 监听 App 真正从后台恢复的时刻，判断"切后台期间是否新产生了一张截图"，
/// 命中则把它暴露成响应式状态，驱动 [AppShell] 上的全局悬浮提示卡片。
///
/// 只在 [AppLifecycleListener.onPause]（真正切到后台）记录时间戳，
/// `onInactive`（例如系统权限弹窗短暂遮挡、下拉控制中心）不处理，
/// 避免和相册权限系统弹窗产生误判循环，导致提示反复弹出。

abstract class _$ScreenshotSuggestionController
    extends $Notifier<ScreenshotSuggestion?> {
  ScreenshotSuggestion? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ScreenshotSuggestion?, ScreenshotSuggestion?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ScreenshotSuggestion?, ScreenshotSuggestion?>,
              ScreenshotSuggestion?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
