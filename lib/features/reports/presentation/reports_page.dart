import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/categories/category_providers.dart';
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
/// (真实数据) + 家庭分摊(静态占位，不在本次范围) + 余额变化入口。
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _range = 'month';
  DateTimeRange? _customRange;

  static const _rangeLabels = {
    'week': '周',
    'month': '月',
    'quarter': '季度',
    'year': '年',
    'custom': '自定义',
  };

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

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _periodLabel(PeriodRange period) {
    switch (_range) {
      case 'custom':
      case 'week':
        return '${_fmtDate(period.start)} ~ ${_fmtDate(period.end.subtract(const Duration(days: 1)))}';
      case 'year':
        return '${period.start.year}年';
      case 'quarter':
        final quarter = (period.start.month - 1) ~/ 3 + 1;
        return '${period.start.year}年 第$quarter季度';
      case 'month':
      default:
        return '${period.start.year}年${period.start.month}月';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final period = PeriodRange.of(_range, customRange: _customRange);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);

    final periodTransactionsAsync =
        ref.watch(transactionsByDateRangeProvider(period.start, period.end));
    final monthTransactionsAsync =
        ref.watch(transactionsByDateRangeProvider(monthStart, monthEnd));
    final categoriesAsync = ref.watch(categoryListProvider);
    final budgetsAsync = ref.watch(budgetListProvider);
    final adjustmentsAsync = ref.watch(balanceAdjustmentHistoryProvider);

    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <Category>[])
        category.id: category.name,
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
              dropdownMenuEntries: _rangeLabels.entries
                  .map((e) => DropdownMenuEntry(value: e.key, label: e.value))
                  .toList(),
            ),
          ],
        ),
        Text(_periodLabel(period), style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
        SizedBox(height: 12.h),
        periodTransactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Text(l10n.reportsLoadErrorMessage(e.toString())),
          data: (periodTransactions) {
            final expenseTxns =
                periodTransactions.where((t) => t.type == TransactionType.expense).toList();
            final totalExpense = expenseTxns.fold(0.0, (sum, t) => sum + t.amount);

            final byCategory = <String, double>{};
            for (final txn in expenseTxns) {
              final key = txn.categoryId ?? '';
              byCategory[key] = (byCategory[key] ?? 0) + txn.amount;
            }
            final sortedCategories = byCategory.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            final budgets = budgetsAsync.value ?? const <BudgetWithSpent>[];
            final budgetRemaining = budgets.fold(0.0, (sum, b) => sum + b.remaining);

            return Card(
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('支出总额', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                        Text('¥ ${totalExpense.toStringAsFixed(2)}',
                            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    _CategoryRow(
                      label: '预算剩余(本月)',
                      value: '¥ ${budgetRemaining.toStringAsFixed(2)}',
                      isIncome: budgetRemaining >= 0,
                    ),
                    Divider(height: 20.h),
                    if (sortedCategories.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        child: Text(
                          l10n.reportsNoExpenseMessage,
                          style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                        ),
                      )
                    else
                      for (final entry in sortedCategories)
                        _CategoryRow(
                          label: categoryNames[entry.key] ?? entry.key,
                          value: totalExpense <= 0
                              ? '¥ ${entry.value.toStringAsFixed(2)}'
                              : '¥ ${entry.value.toStringAsFixed(2)} · ${(entry.value / totalExpense * 100).toStringAsFixed(0)}%',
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('家庭 / 朋友分摊', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      child: Text('2 笔未结算',
                          style: TextStyle(color: AppColors.accent, fontSize: 12.sp)),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                const _CategoryRow(label: '你应收 Alex', value: '+¥ 240', isIncome: true),
                const _CategoryRow(label: '你应付 Sam', value: '-¥ 80'),
              ],
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('余额变化', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                SizedBox(height: 6.h),
                Text(
                  _balanceChangeSummary(monthTransactionsAsync.value, adjustmentsAsync.value,
                      monthStart, monthEnd),
                  style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                ),
                SizedBox(height: 10.h),
                FilledButton.tonal(
                    onPressed: () => context.push(AppRoutes.balanceAdjustmentHistory),
                    child: Text('查看修改记录', style: TextStyle(fontSize: 13.sp))),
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
    final monthAdjustments = (adjustments ?? const <BalanceAdjustment>[])
        .where((a) => !a.adjustedAt.isBefore(monthStart) && a.adjustedAt.isBefore(monthEnd));
    final netAdjustment = monthAdjustments.fold(0.0, (sum, a) => sum + a.deltaAmount);
    final txnSign = netTxn >= 0 ? '+' : '';
    final adjustmentSign = netAdjustment >= 0 ? '+' : '';
    return '本月交易变化 $txnSign¥${netTxn.toStringAsFixed(0)} · 手动调整 $adjustmentSign¥${netAdjustment.toStringAsFixed(0)}';
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.label, required this.value, this.isIncome = false});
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
          Text(value,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: isIncome ? AppColors.accent : AppColors.ink,
              )),
        ],
      ),
    );
  }
}
