// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 所有账户的余额调整审计记录，按调整时间倒序，供 Task 6 的记录查看页使用。

@ProviderFor(balanceAdjustmentHistory)
final balanceAdjustmentHistoryProvider = BalanceAdjustmentHistoryProvider._();

/// 所有账户的余额调整审计记录，按调整时间倒序，供 Task 6 的记录查看页使用。

final class BalanceAdjustmentHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BalanceAdjustment>>,
          List<BalanceAdjustment>,
          FutureOr<List<BalanceAdjustment>>
        >
    with
        $FutureModifier<List<BalanceAdjustment>>,
        $FutureProvider<List<BalanceAdjustment>> {
  /// 所有账户的余额调整审计记录，按调整时间倒序，供 Task 6 的记录查看页使用。
  BalanceAdjustmentHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'balanceAdjustmentHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$balanceAdjustmentHistoryHash();

  @$internal
  @override
  $FutureProviderElement<List<BalanceAdjustment>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BalanceAdjustment>> create(Ref ref) {
    return balanceAdjustmentHistory(ref);
  }
}

String _$balanceAdjustmentHistoryHash() =>
    r'22b48420414626305171e4931c7da2b19381ddf4';

/// 账户列表状态，`build()` 直接订阅仓库的响应式流，账户新增或余额变化
/// (记账/转账/手动调整)都会自动推送新列表，不需要手动 `invalidateSelf`。

@ProviderFor(AccountList)
final accountListProvider = AccountListProvider._();

/// 账户列表状态，`build()` 直接订阅仓库的响应式流，账户新增或余额变化
/// (记账/转账/手动调整)都会自动推送新列表，不需要手动 `invalidateSelf`。
final class AccountListProvider
    extends $StreamNotifierProvider<AccountList, List<Account>> {
  /// 账户列表状态，`build()` 直接订阅仓库的响应式流，账户新增或余额变化
  /// (记账/转账/手动调整)都会自动推送新列表，不需要手动 `invalidateSelf`。
  AccountListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountListHash();

  @$internal
  @override
  AccountList create() => AccountList();
}

String _$accountListHash() => r'e866821b578ff73b1e7c34e837658086767c53db';

/// 账户列表状态，`build()` 直接订阅仓库的响应式流，账户新增或余额变化
/// (记账/转账/手动调整)都会自动推送新列表，不需要手动 `invalidateSelf`。

abstract class _$AccountList extends $StreamNotifier<List<Account>> {
  Stream<List<Account>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Account>>, List<Account>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Account>>, List<Account>>,
              AsyncValue<List<Account>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
