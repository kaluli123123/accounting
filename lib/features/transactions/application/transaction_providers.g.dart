// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
/// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。

@ProviderFor(transactionsByDateRange)
final transactionsByDateRangeProvider = TransactionsByDateRangeFamily._();

/// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
/// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。

final class TransactionsByDateRangeProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Transaction>>,
          List<Transaction>,
          Stream<List<Transaction>>
        >
    with
        $FutureModifier<List<Transaction>>,
        $StreamProvider<List<Transaction>> {
  /// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
  /// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。
  TransactionsByDateRangeProvider._({
    required TransactionsByDateRangeFamily super.from,
    required (DateTime, DateTime) super.argument,
  }) : super(
         retry: null,
         name: r'transactionsByDateRangeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$transactionsByDateRangeHash();

  @override
  String toString() {
    return r'transactionsByDateRangeProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<Transaction>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Transaction>> create(Ref ref) {
    final argument = this.argument as (DateTime, DateTime);
    return transactionsByDateRange(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is TransactionsByDateRangeProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$transactionsByDateRangeHash() =>
    r'993fa6217d6d5c9cefdb60f22e4c8c895a6a3305';

/// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
/// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。

final class TransactionsByDateRangeFamily extends $Family
    with
        $FunctionalFamilyOverride<
          Stream<List<Transaction>>,
          (DateTime, DateTime)
        > {
  TransactionsByDateRangeFamily._()
    : super(
        retry: null,
        name: r'transactionsByDateRangeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
  /// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。

  TransactionsByDateRangeProvider call(DateTime start, DateTime end) =>
      TransactionsByDateRangeProvider._(argument: (start, end), from: this);

  @override
  String toString() => r'transactionsByDateRangeProvider';
}
