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
      debugPrint('Transaction deletion failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.transactionDeleteFailedMessage)),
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

    final transactionSlivers = transactionsAsync.when<List<Widget>>(
      loading: () => [
        const SliverToBoxAdapter(
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (e, st) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
            child: Text(l10n.homeLoadErrorMessage),
          ),
        ),
      ],
      data: (transactions) => [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          sliver: SliverToBoxAdapter(
            child: _IncomeExpenseSummary(transactions: transactions),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 10.h)),
        if (transactions.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
              child: Text(
                l10n.homeEmptyTransactionsMessage,
                style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            sliver: SliverList.builder(
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final txn = transactions[index];
                final hasMerchant = txn.merchant?.isNotEmpty == true;
                final typeLabel = switch (txn.type) {
                  TransactionType.expense => l10n.transactionTypeExpenseLabel,
                  TransactionType.income => l10n.transactionTypeIncomeLabel,
                  TransactionType.transfer => l10n.transactionTypeTransferLabel,
                  TransactionType.balanceAdjustment =>
                    l10n.transactionTypeBalanceAdjustmentLabel,
                };
                final date = _formatDateLabel(context, l10n, txn.occurredAt);
                final details = [
                  if (hasMerchant) typeLabel,
                  if (txn.type == TransactionType.income ||
                      txn.type == TransactionType.expense)
                    categoryNames[txn.categoryId] ?? l10n.categoryUnknownLabel,
                  if (txn.status == TransactionStatus.pending)
                    l10n.entryStatusPendingLabel,
                ].join(' · ');
                final isFirst = index == 0;
                final isLast = index == transactions.length - 1;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.vertical(
                      top: isFirst ? Radius.circular(12.r) : Radius.zero,
                      bottom: isLast ? Radius.circular(12.r) : Radius.zero,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: _TransactionRow(
                      merchant: hasMerchant ? txn.merchant! : typeLabel,
                      meta: details.isEmpty
                          ? date
                          : l10n.homeTransactionMeta(date, details),
                      amount: _formatAmount(context, txn),
                      isIncome: txn.type == TransactionType.income,
                      showDivider: !isLast,
                      onEdit: txn.type == TransactionType.balanceAdjustment
                          ? null
                          : () => _editTransaction(txn, categoryNames),
                      onDelete: txn.type == TransactionType.balanceAdjustment
                          ? null
                          : () => _deleteTransaction(txn),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16.w, 16.w, 16.w, 8.h),
          sliver: SliverList.list(
            children: [
              _BalanceSummary(balancesByCurrency: balancesByCurrency),
              SizedBox(height: 18.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.homeTransactionsTitle,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  DropdownMenu<String>(
                    initialSelection: _range,
                    onSelected: _onRangeSelected,
                    label: Text(l10n.homePeriodFilterLabel),
                    textStyle: TextStyle(fontSize: 13.sp),
                    dropdownMenuEntries: rangeLabels.entries
                        .map(
                          (entry) => DropdownMenuEntry(
                            value: entry.key,
                            label: entry.value,
                          ),
                        )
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
            ],
          ),
        ),
        ...transactionSlivers,
        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
      ],
    );
  }
}

class _IncomeExpenseSummary extends StatelessWidget {
  const _IncomeExpenseSummary({required this.transactions});

  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final incomeByCurrency = <String, double>{};
    final expenseByCurrency = <String, double>{};
    for (final transaction in transactions) {
      if (transaction.status != TransactionStatus.settled) {
        continue;
      }
      switch (transaction.type) {
        case TransactionType.income:
          incomeByCurrency.update(
            transaction.currencyCode,
            (value) => value + transaction.amount,
            ifAbsent: () => transaction.amount,
          );
          break;
        case TransactionType.expense:
          expenseByCurrency.update(
            transaction.currencyCode,
            (value) => value + transaction.amount,
            ifAbsent: () => transaction.amount,
          );
          break;
        case TransactionType.transfer:
        case TransactionType.balanceAdjustment:
          break;
      }
    }
    final currencies = {
      ...incomeByCurrency.keys,
      ...expenseByCurrency.keys,
    }.toList()..sort();

    String money(double value, String currencyCode) {
      return NumberFormat.simpleCurrency(
        name: currencyCode,
        locale: Localizations.localeOf(context).toLanguageTag(),
      ).format(value);
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.homeIncomeExpenseSummaryTitle,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            if (currencies.isEmpty)
              Text(
                l10n.homeNoSettledActivityMessage,
                style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
              )
            else
              for (final currencyCode in currencies)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currencyCode,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      for (final (label, amount, color) in [
                        (
                          l10n.homeIncomeLabel,
                          incomeByCurrency[currencyCode] ?? 0.0,
                          Theme.of(context).colorScheme.primary,
                        ),
                        (
                          l10n.homeExpenseLabel,
                          expenseByCurrency[currencyCode] ?? 0.0,
                          Theme.of(context).colorScheme.onSurface,
                        ),
                      ])
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(label),
                            Flexible(
                              child: Text(
                                money(amount, currencyCode),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color: color,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
          ],
        ),
      ),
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
        color: const Color(0xFF142C46),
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
                    Flexible(
                      child: Text(
                        NumberFormat.simpleCurrency(
                          name: entry.key,
                          locale: Localizations.localeOf(context)
                              .toLanguageTag(),
                        ).format(entry.value),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w700,
                        ),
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
    this.showDivider = true,
    this.onEdit,
    this.onDelete,
  });
  final String merchant;
  final String meta;
  final String amount;
  final bool isIncome;
  final bool showDivider;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: showDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            )
          : null,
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
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 15.sp,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w700,
                color: isIncome
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<_TransactionAction>(
              tooltip: AppLocalizations.of(context)!.transactionActionsTooltip,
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
    );
  }
}

enum _TransactionAction { edit, delete }
