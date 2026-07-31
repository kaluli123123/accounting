import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/period_range.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/balance_adjustment.dart';
import '../../budgets/application/budget_providers.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/transaction.dart';

typedef _CurrencyReportData = ({
  double budgetRemaining,
  List<MapEntry<String, double>> categoryExpenses,
  String currencyCode,
  double totalExpense,
  double totalIncome,
});

typedef _BalanceChangeData = ({
  Map<String, double> adjustments,
  List<String> currencyCodes,
  Map<String, double> transactions,
});

/// 报表页：时间范围切换(周/月/季度/年/自定义) + 收支总额/预算剩余/
/// 支出分类占比(真实数据) + 余额变化审计入口。
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _range = 'month';
  DateTimeRange? _customRange;
  List<Transaction>? _cachedPeriodTransactions;
  List<BudgetWithSpent>? _cachedBudgets;
  List<_CurrencyReportData>? _cachedReportData;
  List<Transaction>? _cachedMonthTransactions;
  List<BalanceAdjustment>? _cachedAdjustments;
  DateTime? _cachedMonthStart;
  _BalanceChangeData? _cachedBalanceChangeData;

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _customRange,
    );
    if (picked != null) setState(() => _customRange = picked);
  }

  void _onRangeSelected(String? value) {
    if (value == null) return;
    setState(() => _range = value);
    if (value == 'custom') _pickCustomRange();
  }

  String _periodLabel(
    BuildContext context,
    AppLocalizations l10n,
    PeriodRange period,
  ) {
    final localizations = MaterialLocalizations.of(context);
    switch (_range) {
      case 'custom':
      case 'week':
        return l10n.reportsDateRange(
          localizations.formatShortDate(period.start),
          localizations.formatShortDate(
            period.end.subtract(const Duration(days: 1)),
          ),
        );
      case 'year':
        return l10n.reportsYearPeriod(period.start.year);
      case 'quarter':
        final quarter = (period.start.month - 1) ~/ 3 + 1;
        return l10n.reportsQuarterPeriod(period.start.year, quarter);
      case 'month':
      default:
        return l10n.reportsMonthPeriod(period.start.year, period.start.month);
    }
  }

  String _money(BuildContext context, double value, String currencyCode) {
    return NumberFormat.simpleCurrency(
      name: currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final period = PeriodRange.of(_range, customRange: _customRange);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);

    final periodTransactionsAsync = ref.watch(
      transactionsByDateRangeProvider(period.start, period.end),
    );
    final monthTransactionsAsync = ref.watch(
      transactionsByDateRangeProvider(monthStart, monthEnd),
    );
    final categoriesAsync = ref.watch(categoryListProvider);
    final budgetsAsync = ref.watch(budgetListProvider);
    final adjustmentsAsync = ref.watch(balanceAdjustmentHistoryProvider);
    final rangeLabels = {
      'week': l10n.periodWeekLabel,
      'month': l10n.periodMonthLabel,
      'quarter': l10n.periodQuarterLabel,
      'year': l10n.periodYearLabel,
      'custom': l10n.reportsCustomRangeLabel,
    };

    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <Category>[])
        category.id: categoryDisplayName(l10n, category),
    };

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DropdownMenu<String>(
              initialSelection: _range,
              onSelected: _onRangeSelected,
              label: Text(l10n.reportsPeriodFilterLabel),
              dropdownMenuEntries: rangeLabels.entries
                  .map((e) => DropdownMenuEntry(value: e.key, label: e.value))
                  .toList(),
            ),
          ],
        ),
        Text(
          _periodLabel(context, l10n, period),
          style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
        ),
        SizedBox(height: 12.h),
        periodTransactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Text(l10n.reportsLoadErrorMessage),
          data: (periodTransactions) {
            final budgets = budgetsAsync.value ?? const <BudgetWithSpent>[];
            final reportData = _summarizeReport(periodTransactions, budgets);

            return Card(
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (reportData.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        child: Text(
                          l10n.reportsNoActivityMessage,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                        ),
                      )
                    else
                      for (final data in reportData)
                        _CurrencyReportSection(
                          data: data,
                          categoryNames: categoryNames,
                        ),
                  ],
                ),
              ),
            );
          },
        ),
        SizedBox(height: 10.h),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.reportsBalanceChangeTitle,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  _balanceChangeSummary(
                    context,
                    l10n,
                    monthTransactionsAsync.value,
                    adjustmentsAsync.value,
                    monthStart,
                    monthEnd,
                  ),
                  style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                ),
                SizedBox(height: 10.h),
                FilledButton.tonal(
                  onPressed: () =>
                      context.push(AppRoutes.balanceAdjustmentHistory),
                  child: Text(
                    l10n.reportsViewBalanceHistoryButton,
                    style: TextStyle(fontSize: 13.sp),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Drift/Riverpod 会在交易或预算改变时发出新的列表实例；缓存同一实例的聚合
  /// 结果，避免主题、语言或其他页面状态触发重建时重复扫描整批报表数据。
  List<_CurrencyReportData> _summarizeReport(
    List<Transaction> transactions,
    List<BudgetWithSpent> budgets,
  ) {
    if (identical(transactions, _cachedPeriodTransactions) &&
        identical(budgets, _cachedBudgets) &&
        _cachedReportData != null) {
      return _cachedReportData!;
    }

    final currencyCodes = <String>{};
    final totalExpenses = <String, double>{};
    final totalIncomes = <String, double>{};
    final budgetRemaining = <String, double>{};
    final expensesByCurrencyAndCategory = <String, Map<String, double>>{};

    for (final transaction in transactions) {
      if (transaction.status != TransactionStatus.settled) {
        continue;
      }
      final currencyCode = transaction.currencyCode;
      switch (transaction.type) {
        case TransactionType.expense:
          currencyCodes.add(currencyCode);
          totalExpenses.update(
            currencyCode,
            (value) => value + transaction.amount,
            ifAbsent: () => transaction.amount,
          );
          final categoryId = transaction.categoryId ?? '';
          expensesByCurrencyAndCategory
              .putIfAbsent(currencyCode, () => <String, double>{})
              .update(
                categoryId,
                (value) => value + transaction.amount,
                ifAbsent: () => transaction.amount,
              );
          break;
        case TransactionType.income:
          currencyCodes.add(currencyCode);
          totalIncomes.update(
            currencyCode,
            (value) => value + transaction.amount,
            ifAbsent: () => transaction.amount,
          );
          break;
        case TransactionType.transfer:
        case TransactionType.balanceAdjustment:
          break;
      }
    }

    for (final item in budgets) {
      final currencyCode = item.budget.currencyCode;
      currencyCodes.add(currencyCode);
      budgetRemaining.update(
        currencyCode,
        (value) => value + item.remaining,
        ifAbsent: () => item.remaining,
      );
    }

    final sortedCurrencyCodes = currencyCodes.toList()..sort();
    final result = <_CurrencyReportData>[];
    for (final currencyCode in sortedCurrencyCodes) {
      final categoryExpenses =
          expensesByCurrencyAndCategory[currencyCode]?.entries.toList() ??
          <MapEntry<String, double>>[];
      categoryExpenses.sort((a, b) => b.value.compareTo(a.value));
      result.add((
        budgetRemaining: budgetRemaining[currencyCode] ?? 0,
        categoryExpenses: categoryExpenses,
        currencyCode: currencyCode,
        totalExpense: totalExpenses[currencyCode] ?? 0,
        totalIncome: totalIncomes[currencyCode] ?? 0,
      ));
    }

    _cachedPeriodTransactions = transactions;
    _cachedBudgets = budgets;
    _cachedReportData = result;
    return result;
  }

  /// "本月交易变化"(expense/income 净额) + "手动调整"(当月 BalanceAdjustment
  /// 的 deltaAmount 求和)，两者都固定按自然月计算，和页面顶部的 `_range`
  /// 筛选器无关(这张卡片的文案本身就写死"本月")。
  String _balanceChangeSummary(
    BuildContext context,
    AppLocalizations l10n,
    List<Transaction>? monthTransactions,
    List<BalanceAdjustment>? adjustments,
    DateTime monthStart,
    DateTime monthEnd,
  ) {
    final data = _summarizeBalanceChanges(
      monthTransactions,
      adjustments,
      monthStart,
      monthEnd,
    );
    if (data.currencyCodes.isEmpty) {
      return l10n.reportsNoBalanceChangeMessage;
    }
    return data.currencyCodes
        .map(
          (currencyCode) => l10n.reportsCurrencyBalanceChangeSummary(
            currencyCode,
            _money(context, data.transactions[currencyCode] ?? 0, currencyCode),
            _money(context, data.adjustments[currencyCode] ?? 0, currencyCode),
          ),
        )
        .join('\n');
  }

  /// 缓存固定自然月的净交易与余额调整聚合；只有底层列表或月份改变时才重算。
  _BalanceChangeData _summarizeBalanceChanges(
    List<Transaction>? monthTransactions,
    List<BalanceAdjustment>? adjustments,
    DateTime monthStart,
    DateTime monthEnd,
  ) {
    if (identical(monthTransactions, _cachedMonthTransactions) &&
        identical(adjustments, _cachedAdjustments) &&
        monthStart == _cachedMonthStart &&
        _cachedBalanceChangeData != null) {
      return _cachedBalanceChangeData!;
    }

    final netTransactions = <String, double>{};
    for (final transaction in monthTransactions ?? const <Transaction>[]) {
      if (transaction.status == TransactionStatus.pending) {
        continue;
      }
      final delta = switch (transaction.type) {
        TransactionType.expense => -transaction.amount,
        TransactionType.income => transaction.amount,
        TransactionType.transfer || TransactionType.balanceAdjustment => 0.0,
      };
      netTransactions.update(
        transaction.currencyCode,
        (value) => value + delta,
        ifAbsent: () => delta,
      );
    }
    final monthAdjustments = (adjustments ?? const <BalanceAdjustment>[]).where(
      (a) =>
          !a.adjustedAt.isBefore(monthStart) && a.adjustedAt.isBefore(monthEnd),
    );
    final netAdjustments = <String, double>{};
    for (final adjustment in monthAdjustments) {
      netAdjustments.update(
        adjustment.currencyCode,
        (value) => value + adjustment.deltaAmount,
        ifAbsent: () => adjustment.deltaAmount,
      );
    }
    final currencyCodes = {
      ...netTransactions.keys,
      ...netAdjustments.keys,
    }.toList()..sort();
    final result = (
      adjustments: Map<String, double>.unmodifiable(netAdjustments),
      currencyCodes: List<String>.unmodifiable(currencyCodes),
      transactions: Map<String, double>.unmodifiable(netTransactions),
    );
    _cachedMonthTransactions = monthTransactions;
    _cachedAdjustments = adjustments;
    _cachedMonthStart = monthStart;
    _cachedBalanceChangeData = result;
    return result;
  }
}

class _CurrencyReportSection extends StatelessWidget {
  const _CurrencyReportSection({
    required this.data,
    required this.categoryNames,
  });

  final _CurrencyReportData data;
  final Map<String, String> categoryNames;

  String _money(BuildContext context, double value) {
    return NumberFormat.simpleCurrency(
      name: data.currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.reportsCurrencySectionTitle(data.currencyCode),
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          ),
          _CategoryRow(
            label: l10n.reportsTotalIncomeLabel,
            value: _money(context, data.totalIncome),
            isIncome: true,
          ),
          _CategoryRow(
            label: l10n.reportsTotalExpenseLabel,
            value: _money(context, data.totalExpense),
          ),
          _CategoryRow(
            label: l10n.reportsBudgetRemainingLabel,
            value: _money(context, data.budgetRemaining),
            isIncome: data.budgetRemaining >= 0,
          ),
          if (data.categoryExpenses.isNotEmpty) const Divider(height: 20),
          for (final entry in data.categoryExpenses)
            _CategoryRow(
              label: categoryNames[entry.key] ?? entry.key,
              value: data.totalExpense <= 0
                  ? _money(context, entry.value)
                  : l10n.reportsCategoryAmountShare(
                      _money(context, entry.value),
                      (entry.value / data.totalExpense * 100).toStringAsFixed(
                        0,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.label,
    required this.value,
    this.isIncome = false,
  });
  final String label;
  final String value;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14.sp)),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: isIncome ? AppColors.accent : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
