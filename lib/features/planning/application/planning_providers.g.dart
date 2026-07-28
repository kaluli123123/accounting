// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planning_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 记账模板列表及其写操作，底层变化会通过 Drift 流自动刷新。

@ProviderFor(TransactionTemplateList)
final transactionTemplateListProvider = TransactionTemplateListProvider._();

/// 记账模板列表及其写操作，底层变化会通过 Drift 流自动刷新。
final class TransactionTemplateListProvider
    extends
        $StreamNotifierProvider<
          TransactionTemplateList,
          List<TransactionTemplate>
        > {
  /// 记账模板列表及其写操作，底层变化会通过 Drift 流自动刷新。
  TransactionTemplateListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'transactionTemplateListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$transactionTemplateListHash();

  @$internal
  @override
  TransactionTemplateList create() => TransactionTemplateList();
}

String _$transactionTemplateListHash() =>
    r'd27e2edcb4839e894a60503c15d8939f319869f9';

/// 记账模板列表及其写操作，底层变化会通过 Drift 流自动刷新。

abstract class _$TransactionTemplateList
    extends $StreamNotifier<List<TransactionTemplate>> {
  Stream<List<TransactionTemplate>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<TransactionTemplate>>,
              List<TransactionTemplate>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<TransactionTemplate>>,
                List<TransactionTemplate>
              >,
              AsyncValue<List<TransactionTemplate>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 现金流计划列表及其写操作；计划只用于预测，不会自动生成正式交易。

@ProviderFor(CashFlowRuleList)
final cashFlowRuleListProvider = CashFlowRuleListProvider._();

/// 现金流计划列表及其写操作；计划只用于预测，不会自动生成正式交易。
final class CashFlowRuleListProvider
    extends $StreamNotifierProvider<CashFlowRuleList, List<CashFlowRule>> {
  /// 现金流计划列表及其写操作；计划只用于预测，不会自动生成正式交易。
  CashFlowRuleListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cashFlowRuleListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cashFlowRuleListHash();

  @$internal
  @override
  CashFlowRuleList create() => CashFlowRuleList();
}

String _$cashFlowRuleListHash() => r'5008339ba4624f41ac613f2496eba04b7b7a98d7';

/// 现金流计划列表及其写操作；计划只用于预测，不会自动生成正式交易。

abstract class _$CashFlowRuleList extends $StreamNotifier<List<CashFlowRule>> {
  Stream<List<CashFlowRule>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<CashFlowRule>>, List<CashFlowRule>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<CashFlowRule>>, List<CashFlowRule>>,
              AsyncValue<List<CashFlowRule>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 以今天为起点生成未来 30 天预测；币种分组，且保留每条规则明细。

@ProviderFor(cashFlowForecast)
final cashFlowForecastProvider = CashFlowForecastProvider._();

/// 以今天为起点生成未来 30 天预测；币种分组，且保留每条规则明细。

final class CashFlowForecastProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CurrencyForecast>>,
          List<CurrencyForecast>,
          FutureOr<List<CurrencyForecast>>
        >
    with
        $FutureModifier<List<CurrencyForecast>>,
        $FutureProvider<List<CurrencyForecast>> {
  /// 以今天为起点生成未来 30 天预测；币种分组，且保留每条规则明细。
  CashFlowForecastProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cashFlowForecastProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cashFlowForecastHash();

  @$internal
  @override
  $FutureProviderElement<List<CurrencyForecast>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CurrencyForecast>> create(Ref ref) {
    return cashFlowForecast(ref);
  }
}

String _$cashFlowForecastHash() => r'27a91ab1fcb42904359682a9ddde2228d151ac5a';
