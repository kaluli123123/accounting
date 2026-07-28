// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 记账弹窗的保存动作：把新增或编辑命令交给交易仓库，仓库在同一个数据库
/// 事务内写流水并联动账户余额。不持有列表状态，只是一次性命令。

@ProviderFor(EntryController)
final entryControllerProvider = EntryControllerProvider._();

/// 记账弹窗的保存动作：把新增或编辑命令交给交易仓库，仓库在同一个数据库
/// 事务内写流水并联动账户余额。不持有列表状态，只是一次性命令。
final class EntryControllerProvider
    extends $NotifierProvider<EntryController, void> {
  /// 记账弹窗的保存动作：把新增或编辑命令交给交易仓库，仓库在同一个数据库
  /// 事务内写流水并联动账户余额。不持有列表状态，只是一次性命令。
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

String _$entryControllerHash() => r'e6f999039ff42df3edf45a67e31287abf555cd84';

/// 记账弹窗的保存动作：把新增或编辑命令交给交易仓库，仓库在同一个数据库
/// 事务内写流水并联动账户余额。不持有列表状态，只是一次性命令。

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
