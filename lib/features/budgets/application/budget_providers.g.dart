// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'budget_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 预算列表状态：`已花费`必须同时对"预算本身变化"和"新增/修改交易"都
/// 保持响应式，所以这里手动合并 `BudgetRepository.watchAll()` 和当前
/// 自然月的 `TransactionRepository.watchByDateRange()` 两个流，而不是
/// 只在预算流更新时才重算一次(那样记一笔之后预算页不会自动刷新)。

@ProviderFor(BudgetList)
final budgetListProvider = BudgetListProvider._();

/// 预算列表状态：`已花费`必须同时对"预算本身变化"和"新增/修改交易"都
/// 保持响应式，所以这里手动合并 `BudgetRepository.watchAll()` 和当前
/// 自然月的 `TransactionRepository.watchByDateRange()` 两个流，而不是
/// 只在预算流更新时才重算一次(那样记一笔之后预算页不会自动刷新)。
final class BudgetListProvider
    extends $StreamNotifierProvider<BudgetList, List<BudgetWithSpent>> {
  /// 预算列表状态：`已花费`必须同时对"预算本身变化"和"新增/修改交易"都
  /// 保持响应式，所以这里手动合并 `BudgetRepository.watchAll()` 和当前
  /// 自然月的 `TransactionRepository.watchByDateRange()` 两个流，而不是
  /// 只在预算流更新时才重算一次(那样记一笔之后预算页不会自动刷新)。
  BudgetListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'budgetListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$budgetListHash();

  @$internal
  @override
  BudgetList create() => BudgetList();
}

String _$budgetListHash() => r'80eb304285e156ef9576a0a98a02e97749ccc247';

/// 预算列表状态：`已花费`必须同时对"预算本身变化"和"新增/修改交易"都
/// 保持响应式，所以这里手动合并 `BudgetRepository.watchAll()` 和当前
/// 自然月的 `TransactionRepository.watchByDateRange()` 两个流，而不是
/// 只在预算流更新时才重算一次(那样记一笔之后预算页不会自动刷新)。

abstract class _$BudgetList extends $StreamNotifier<List<BudgetWithSpent>> {
  Stream<List<BudgetWithSpent>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<BudgetWithSpent>>, List<BudgetWithSpent>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<BudgetWithSpent>>,
                List<BudgetWithSpent>
              >,
              AsyncValue<List<BudgetWithSpent>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
