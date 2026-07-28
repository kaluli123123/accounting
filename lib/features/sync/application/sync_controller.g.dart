// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 监听身份变化并触发同步；所有网络与冲突规则仍由 [SyncRepository] 实现。

@ProviderFor(SyncController)
final syncControllerProvider = SyncControllerProvider._();

/// 监听身份变化并触发同步；所有网络与冲突规则仍由 [SyncRepository] 实现。
final class SyncControllerProvider
    extends $StreamNotifierProvider<SyncController, SyncSummary> {
  /// 监听身份变化并触发同步；所有网络与冲突规则仍由 [SyncRepository] 实现。
  SyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncControllerHash();

  @$internal
  @override
  SyncController create() => SyncController();
}

String _$syncControllerHash() => r'46a06400efb28f8420c1bff2dbe471be1feb6385';

/// 监听身份变化并触发同步；所有网络与冲突规则仍由 [SyncRepository] 实现。

abstract class _$SyncController extends $StreamNotifier<SyncSummary> {
  Stream<SyncSummary> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SyncSummary>, SyncSummary>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SyncSummary>, SyncSummary>,
              AsyncValue<SyncSummary>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
