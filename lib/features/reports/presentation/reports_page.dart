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

/// 报表页：时间范围切换(周/月/季度/年/自定义) + 支出总额/预算剩余/分类占比
/// (真实数据) + 余额变化审计入口。
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _range = 'month';
  DateTimeRange? _customRange;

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

  String _money(BuildContext context, double value) {
    return NumberFormat.simpleCurrency(
      name: 'CNY',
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
          error: (e, st) => Text(l10n.reportsLoadErrorMessage(e.toString())),
          data: (periodTransactions) {
            final expenseTxns = periodTransactions
                .where((t) => t.type == TransactionType.expense)
                .toList();
            final totalExpense = expenseTxns.fold(
              0.0,
              (sum, t) => sum + t.amount,
            );

            final byCategory = <String, double>{};
            for (final txn in expenseTxns) {
              final key = txn.categoryId ?? '';
              byCategory[key] = (byCategory[key] ?? 0) + txn.amount;
            }
            final sortedCategories = byCategory.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            final budgets = budgetsAsync.value ?? const <BudgetWithSpent>[];
            final budgetRemaining = budgets.fold(
              0.0,
              (sum, b) => sum + b.remaining,
            );

            return Card(
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.reportsTotalExpenseLabel,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _money(context, totalExpense),
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    _CategoryRow(
                      label: l10n.reportsBudgetRemainingLabel,
                      value: _money(context, budgetRemaining),
                      isIncome: budgetRemaining >= 0,
                    ),
                    Divider(height: 20.h),
                    if (sortedCategories.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        child: Text(
                          l10n.reportsNoExpenseMessage,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                        ),
                      )
                    else
                      for (final entry in sortedCategories)
                        _CategoryRow(
                          label: categoryNames[entry.key] ?? entry.key,
                          value: totalExpense <= 0
                              ? _money(context, entry.value)
                              : l10n.reportsCategoryAmountShare(
                                  _money(context, entry.value),
                                  (entry.value / totalExpense * 100)
                                      .toStringAsFixed(0),
                                ),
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
    final txns = monthTransactions ?? const <Transaction>[];
    final netTxn = txns.fold(0.0, (sum, t) {
      if (t.type == TransactionType.expense) return sum - t.amount;
      if (t.type == TransactionType.income) return sum + t.amount;
      return sum;
    });
    final monthAdjustments = (adjustments ?? const <BalanceAdjustment>[]).where(
      (a) =>
          !a.adjustedAt.isBefore(monthStart) && a.adjustedAt.isBefore(monthEnd),
    );
    final netAdjustment = monthAdjustments.fold(
      0.0,
      (sum, a) => sum + a.deltaAmount,
    );
    return l10n.reportsBalanceChangeSummary(
      _money(context, netTxn),
      _money(context, netAdjustment),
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
