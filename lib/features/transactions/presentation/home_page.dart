import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/period_range.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../application/entry_controller.dart';
import '../../../core/categories/category_providers.dart';
import '../../../core/categories/domain/category.dart';
import '../application/transaction_providers.dart';
import '../domain/transaction.dart';
import 'entry_sheet.dart';

/// 首页：按币种分组展示账户余额，并按时间范围展示真实交易流水。
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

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

  String _customRangeLabel(BuildContext context, AppLocalizations l10n) {
    final range = _customRange;
    if (range == null) return l10n.homeSelectDateRange;
    final localizations = MaterialLocalizations.of(context);
    return l10n.reportsDateRange(
      localizations.formatShortDate(range.start),
      localizations.formatShortDate(range.end),
    );
  }

  String _formatDateLabel(
    BuildContext context,
    AppLocalizations l10n,
    DateTime date,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txnDate = DateTime(date.year, date.month, date.day);
    if (txnDate == today) return l10n.homeTodayLabel;
    if (txnDate == today.subtract(const Duration(days: 1))) {
      return l10n.homeYesterdayLabel;
    }
    return MaterialLocalizations.of(context).formatShortDate(date);
  }

  String _formatAmount(BuildContext context, Transaction transaction) {
    final formatted = NumberFormat.simpleCurrency(
      name: transaction.currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(transaction.amount);
    return switch (transaction.type) {
      TransactionType.income => '+$formatted',
      TransactionType.expense => '-$formatted',
      TransactionType.transfer ||
      TransactionType.balanceAdjustment => formatted,
    };
  }

  /// 打开编辑表单并用现有交易字段预填；保存前仍由用户人工确认。
  Future<void> _editTransaction(
    Transaction transaction,
    Map<String, String> categoryNames,
  ) {
    return showEntrySheet(
      context,
      transactionId: transaction.id,
      prefill: TransactionPrefill(
        type: transaction.type,
        amount: transaction.amount,
        currencyCode: transaction.currencyCode,
        occurredAt: transaction.occurredAt,
        status: transaction.status,
        categoryId: transaction.categoryId,
        categoryLabel: categoryNames[transaction.categoryId],
        accountId: transaction.accountId,
        fromAccountId: transaction.fromAccountId,
        toAccountId: transaction.toAccountId,
        merchant: transaction.merchant,
        note: transaction.note,
      ),
    );
  }

  /// 二次确认后删除交易，仓库会原子恢复该交易对账户余额造成的影响。
  Future<void> _deleteTransaction(Transaction transaction) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.transactionDeleteConfirmTitle),
        content: Text(l10n.transactionDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.categoryDialogCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.categoryDialogDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(entryControllerProvider.notifier)
          .deleteEntry(transaction.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.transactionDeletedSnackbar)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.transactionDeleteFailedMessage(error.toString())),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final period = PeriodRange.of(_range, customRange: _customRange);
    final accountsAsync = ref.watch(accountListProvider);
    final transactionsAsync = ref.watch(
      transactionsByDateRangeProvider(period.start, period.end),
    );
    final categoriesAsync = ref.watch(categoryListProvider);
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

    final balancesByCurrency = <String, double>{};
    for (final account in accountsAsync.value ?? const <Account>[]) {
      balancesByCurrency.update(
        account.currencyCode,
        (value) => value + account.balance,
        ifAbsent: () => account.balance,
      );
    }

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        _BalanceSummary(balancesByCurrency: balancesByCurrency),
        SizedBox(height: 18.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.homeTransactionsTitle,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
            DropdownMenu<String>(
              initialSelection: _range,
              onSelected: _onRangeSelected,
              textStyle: TextStyle(fontSize: 13.sp),
              dropdownMenuEntries: rangeLabels.entries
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
              child: Text(
                _customRangeLabel(context, l10n),
                style: TextStyle(fontSize: 12.sp),
              ),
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
                            : switch (txn.type) {
                                TransactionType.expense =>
                                  l10n.transactionTypeExpenseLabel,
                                TransactionType.income =>
                                  l10n.transactionTypeIncomeLabel,
                                TransactionType.transfer =>
                                  l10n.transactionTypeTransferLabel,
                                TransactionType.balanceAdjustment =>
                                  l10n.transactionTypeBalanceAdjustmentLabel,
                              },
                        meta: l10n.homeTransactionMeta(
                          _formatDateLabel(context, l10n, txn.occurredAt),
                          [
                            txn.type == TransactionType.transfer
                                ? l10n.transactionTypeTransferLabel
                                : (categoryNames[txn.categoryId] ??
                                      l10n.categoryUnknownLabel),
                            if (txn.status == TransactionStatus.pending)
                              l10n.entryStatusPendingLabel,
                          ].join(' · '),
                        ),
                        amount: _formatAmount(context, txn),
                        isIncome: txn.type == TransactionType.income,
                        onEdit: txn.type == TransactionType.balanceAdjustment
                            ? null
                            : () => _editTransaction(txn, categoryNames),
                        onDelete: txn.type == TransactionType.balanceAdjustment
                            ? null
                            : () => _deleteTransaction(txn),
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

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({required this.balancesByCurrency});

  final Map<String, double> balancesByCurrency;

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
          Text(
            AppLocalizations.of(context)!.homeAccountBalancesTitle,
            style: TextStyle(color: Colors.white70, fontSize: 12.sp),
          ),
          SizedBox(height: 10.h),
          if (balancesByCurrency.isEmpty)
            Text(
              AppLocalizations.of(context)!.homeNoAccountsBalanceMessage,
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
            )
          else
            for (final entry in balancesByCurrency.entries)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 4.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: TextStyle(color: Colors.white70, fontSize: 13.sp),
                    ),
                    Text(
                      NumberFormat.simpleCurrency(
                        name: entry.key,
                        locale: Localizations.localeOf(context).toLanguageTag(),
                      ).format(entry.value),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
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
    this.onEdit,
    this.onDelete,
  });
  final String merchant;
  final String meta;
  final String amount;
  final bool isIncome;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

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
                Text(
                  merchant,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  meta,
                  style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                amount,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: isIncome ? AppColors.accent : AppColors.ink,
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<_TransactionAction>(
                  tooltip: AppLocalizations.of(
                    context,
                  )!.transactionActionsTooltip,
                  onSelected: (action) {
                    switch (action) {
                      case _TransactionAction.edit:
                        onEdit?.call();
                      case _TransactionAction.delete:
                        onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      PopupMenuItem(
                        value: _TransactionAction.edit,
                        child: Text(
                          AppLocalizations.of(context)!.transactionEditAction,
                        ),
                      ),
                    if (onDelete != null)
                      PopupMenuItem(
                        value: _TransactionAction.delete,
                        child: Text(
                          AppLocalizations.of(context)!.transactionDeleteAction,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _TransactionAction { edit, delete }
