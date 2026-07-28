// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rasp_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 启动 freeRASP 并把原生威胁回调转换成可展示的响应式状态。

@ProviderFor(RaspController)
final raspControllerProvider = RaspControllerProvider._();

/// 启动 freeRASP 并把原生威胁回调转换成可展示的响应式状态。
final class RaspControllerProvider
    extends $AsyncNotifierProvider<RaspController, RaspState> {
  /// 启动 freeRASP 并把原生威胁回调转换成可展示的响应式状态。
  RaspControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'raspControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$raspControllerHash();

  @$internal
  @override
  RaspController create() => RaspController();
}

String _$raspControllerHash() => r'39c1caea3428134ec376757ebf797aad9c1898c9';

/// 启动 freeRASP 并把原生威胁回调转换成可展示的响应式状态。

abstract class _$RaspController extends $AsyncNotifier<RaspState> {
  FutureOr<RaspState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<RaspState>, RaspState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RaspState>, RaspState>,
              AsyncValue<RaspState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
