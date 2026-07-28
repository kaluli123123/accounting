import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_display_name.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/transaction.dart';

/// 共同账本：交易可见性继承账户归属，只展示共同账户及其真实流水。
class FamilyPage extends ConsumerWidget {
  const FamilyPage({super.key});

  bool _belongsToSharedAccount(
    Transaction transaction,
    Set<String> sharedAccountIds,
  ) {
    return switch (transaction.type) {
      TransactionType.expense || TransactionType.income =>
        sharedAccountIds.contains(transaction.accountId),
      TransactionType.transfer =>
        sharedAccountIds.contains(transaction.fromAccountId) ||
            sharedAccountIds.contains(transaction.toAccountId),
      TransactionType.balanceAdjustment => false,
    };
  }

  String _transactionLabel(AppLocalizations l10n, Transaction transaction) {
    final merchant = transaction.merchant?.trim();
    if (merchant != null && merchant.isNotEmpty) return merchant;
    return switch (transaction.type) {
      TransactionType.expense => l10n.transactionTypeExpenseLabel,
      TransactionType.income => l10n.transactionTypeIncomeLabel,
      TransactionType.transfer => l10n.transactionTypeTransferLabel,
      TransactionType.balanceAdjustment =>
        l10n.transactionTypeBalanceAdjustmentLabel,
    };
  }

  String _accountContext(
    AppLocalizations l10n,
    Transaction transaction,
    Map<String, Account> accountsById,
  ) {
    if (transaction.type == TransactionType.transfer) {
      final fromAccount = accountsById[transaction.fromAccountId];
      final toAccount = accountsById[transaction.toAccountId];
      final from = fromAccount == null
          ? l10n.familyUnknownAccountLabel
          : accountDisplayName(l10n, fromAccount);
      final to = toAccount == null
          ? l10n.familyUnknownAccountLabel
          : accountDisplayName(l10n, toAccount);
      return l10n.familyTransferAccountLine(from, to);
    }
    final account = accountsById[transaction.accountId];
    return account == null
        ? l10n.familyUnknownAccountLabel
        : accountDisplayName(l10n, account);
  }

  String _formattedAmount(BuildContext context, Transaction transaction) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formatted = NumberFormat.simpleCurrency(
      name: transaction.currencyCode,
      locale: locale,
    ).format(transaction.amount);
    return switch (transaction.type) {
      TransactionType.expense => '-$formatted',
      TransactionType.income => '+$formatted',
      TransactionType.transfer ||
      TransactionType.balanceAdjustment => formatted,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);
    final now = DateTime.now();
    final rangeStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 90));
    final rangeEnd = DateTime(now.year, now.month, now.day + 1);
    final transactionsAsync = ref.watch(
      transactionsByDateRangeProvider(rangeStart, rangeEnd),
    );

    return accountsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) =>
          Center(child: Text(l10n.accountLoadErrorMessage(error.toString()))),
      data: (accounts) {
        final sharedAccounts = accounts
            .where((account) => account.ownerType == AccountOwnerType.shared)
            .toList();
        final sharedAccountIds = {
          for (final account in sharedAccounts) account.id,
        };
        final accountsById = {
          for (final account in accounts) account.id: account,
        };

        return ListView(
          padding: EdgeInsets.all(16.w),
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.group_outlined),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            l10n.familySharedLedgerTitle,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      l10n.familySharedLedgerDescription,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.sp,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    TextButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.accountManagement),
                      icon: const Icon(Icons.manage_accounts_outlined),
                      label: Text(l10n.familyManageAccountsButton),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(2.w, 18.h, 2.w, 8.h),
              child: Text(
                l10n.familySharedAccountsTitle(sharedAccounts.length),
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
            ),
            if (sharedAccounts.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Text(
                    l10n.familyNoSharedAccountsMessage,
                    style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (
                      var index = 0;
                      index < sharedAccounts.length;
                      index++
                    ) ...[
                      if (index > 0) const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.account_balance_wallet_outlined,
                        ),
                        title: Text(
                          accountDisplayName(l10n, sharedAccounts[index]),
                        ),
                        subtitle: Text(sharedAccounts[index].currencyCode),
                        trailing: Text(
                          NumberFormat.simpleCurrency(
                            name: sharedAccounts[index].currencyCode,
                            locale: Localizations.localeOf(
                              context,
                            ).toLanguageTag(),
                          ).format(sharedAccounts[index].balance),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(2.w, 18.h, 2.w, 8.h),
              child: Text(
                l10n.familyRecentTransactionsTitle,
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
            ),
            transactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Card(
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Text(l10n.homeLoadErrorMessage(error.toString())),
                ),
              ),
              data: (transactions) {
                final sharedTransactions = transactions
                    .where(
                      (transaction) => _belongsToSharedAccount(
                        transaction,
                        sharedAccountIds,
                      ),
                    )
                    .take(5)
                    .toList();
                if (sharedTransactions.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: EdgeInsets.all(16.w),
                      child: Text(
                        l10n.familyNoSharedTransactionsMessage,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                  );
                }
                return Card(
                  child: Column(
                    children: [
                      for (
                        var index = 0;
                        index < sharedTransactions.length;
                        index++
                      ) ...[
                        if (index > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(
                            _transactionLabel(l10n, sharedTransactions[index]),
                          ),
                          subtitle: Text(
                            l10n.familyTransactionDetailLine(
                              _accountContext(
                                l10n,
                                sharedTransactions[index],
                                accountsById,
                              ),
                              MaterialLocalizations.of(context).formatShortDate(
                                sharedTransactions[index].occurredAt,
                              ),
                            ),
                          ),
                          trailing: Text(
                            _formattedAmount(
                              context,
                              sharedTransactions[index],
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  sharedTransactions[index].type ==
                                      TransactionType.expense
                                  ? AppColors.danger
                                  : AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
