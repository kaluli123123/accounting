import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/period_range.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../../../core/categories/category_providers.dart';
import '../../../core/categories/domain/category.dart';
import '../application/transaction_providers.dart';
import '../domain/transaction.dart';

/// 首页：总可用余额(所有账户余额之和，信用卡欠款在余额调整/记账时已经是
/// 负值，直接相加就是正确的净可用资金) + 交易流水(按 _range 从真实数据
/// 筛选，可上下滑动)。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

/// 交易流水的时间范围筛选，'custom' 对应用户手动选的起止日期。
const _rangeLabels = {
  'week': '周',
  'month': '月',
  'quarter': '季度',
  'year': '年',
  'custom': '自定义',
};

class _HomePageState extends ConsumerState<HomePage> {
  String _range = 'month';
  DateTimeRange? _customRange;

  /// 拉起系统的日期区间选择器，让用户选"自定义"时间范围。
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

  String get _customRangeLabel {
    final range = _customRange;
    if (range == null) return '选择日期范围';
    String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '${fmt(range.start)} ~ ${fmt(range.end)}';
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txnDate = DateTime(date.year, date.month, date.day);
    if (txnDate == today) return '今天';
    if (txnDate == today.subtract(const Duration(days: 1))) return '昨天';
    return '${date.month}月${date.day}日';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final period = PeriodRange.of(_range, customRange: _customRange);
    final accountsAsync = ref.watch(accountListProvider);
    final transactionsAsync = ref.watch(transactionsByDateRangeProvider(period.start, period.end));
    final categoriesAsync = ref.watch(categoryListProvider);
    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <Category>[])
        category.id: category.name,
    };

    final totalBalance =
        (accountsAsync.value ?? const <Account>[]).fold(0.0, (sum, a) => sum + a.balance);

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        _BalanceHero(totalBalance: totalBalance),
        SizedBox(height: 18.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('交易流水', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
            DropdownMenu<String>(
              initialSelection: _range,
              onSelected: _onRangeSelected,
              textStyle: TextStyle(fontSize: 13.sp),
              dropdownMenuEntries: _rangeLabels.entries
                  .map((e) => DropdownMenuEntry(value: e.key, label: e.value))
                  .toList(),
            ),
          ],
        ),
        if (_range == 'custom') ...[
          SizedBox(height: 4.h),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _pickCustomRange,
              child: Text(_customRangeLabel, style: TextStyle(fontSize: 12.sp)),
            ),
          ),
        ],
        SizedBox(height: 8.h),
        transactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Text(l10n.homeLoadErrorMessage(e.toString())),
          data: (transactions) {
            if (transactions.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 20.h),
                child: Text(
                  l10n.homeEmptyTransactionsMessage,
                  style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                  textAlign: TextAlign.center,
                ),
              );
            }
            return Card(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                // 用 Column 而不是内嵌 ListView：交易流水跟着首页整体滚动，
                // 不需要单独一个可滚动区域，避免"滚动嵌套"的手势冲突。
                child: Column(
                  children: [
                    for (final txn in transactions)
                      _TransactionRow(
                        merchant: txn.merchant?.isNotEmpty == true
                            ? txn.merchant!
                            : (txn.type == TransactionType.transfer
                                ? l10n.transactionTypeTransferLabel
                                : (categoryNames[txn.categoryId] ?? '')),
                        meta:
                            '${_formatDateLabel(txn.occurredAt)} · ${txn.type == TransactionType.transfer ? l10n.transactionTypeTransferLabel : (categoryNames[txn.categoryId] ?? '')}',
                        amount: txn.type == TransactionType.income
                            ? '+¥ ${txn.amount.toStringAsFixed(2)}'
                            : txn.type == TransactionType.transfer
                                ? '¥ ${txn.amount.toStringAsFixed(2)}'
                                : '-¥ ${txn.amount.toStringAsFixed(2)}',
                        isIncome: txn.type == TransactionType.income,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.totalBalance});

  final double totalBalance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('总可用余额', style: TextStyle(color: Colors.white70, fontSize: 12.sp)),
          SizedBox(height: 6.h),
          Text('¥ ${totalBalance.toStringAsFixed(2)}',
              style: TextStyle(
                  color: Colors.white, fontSize: 34.sp, fontWeight: FontWeight.w800)),
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('计算余额 ¥ ${totalBalance.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.white70, fontSize: 12.sp)),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(999.r),
                ),
                child: Text('数据可信',
                    style: TextStyle(
                        color: AppColors.accent, fontSize: 12.sp, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.merchant,
    required this.meta,
    required this.amount,
    this.isIncome = false,
  });
  final String merchant;
  final String meta;
  final String amount;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(merchant, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                Text(meta, style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
              ],
            ),
          ),
          Text(amount,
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
