// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 记账弹窗的保存动作：组装一笔 [Transaction] 写入仓库，并按类型联动
/// 更新对应账户的余额(支出减/收入加/转账两个账户各改一边)。不持有列表
/// 状态，只是一次性命令，用完即弃(非 keepAlive)。

@ProviderFor(EntryController)
final entryControllerProvider = EntryControllerProvider._();

/// 记账弹窗的保存动作：组装一笔 [Transaction] 写入仓库，并按类型联动
/// 更新对应账户的余额(支出减/收入加/转账两个账户各改一边)。不持有列表
/// 状态，只是一次性命令，用完即弃(非 keepAlive)。
final class EntryControllerProvider
    extends $NotifierProvider<EntryController, void> {
  /// 记账弹窗的保存动作：组装一笔 [Transaction] 写入仓库，并按类型联动
  /// 更新对应账户的余额(支出减/收入加/转账两个账户各改一边)。不持有列表
  /// 状态，只是一次性命令，用完即弃(非 keepAlive)。
  EntryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryControllerHash();

  @$internal
  @override
  EntryController create() => EntryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$entryControllerHash() => r'9511426b56414cc6e00428bb18a89cbfea287dfb';

/// 记账弹窗的保存动作：组装一笔 [Transaction] 写入仓库，并按类型联动
/// 更新对应账户的余额(支出减/收入加/转账两个账户各改一边)。不持有列表
/// 状态，只是一次性命令，用完即弃(非 keepAlive)。

abstract class _$EntryController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
