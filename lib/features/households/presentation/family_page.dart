import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/firebase/firebase_runtime.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_display_name.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_session.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/transaction.dart';
import '../application/household_controller.dart';
import '../domain/household.dart';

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

  String _householdError(AppLocalizations l10n, Object error) {
    if (error is! HouseholdException) {
      return l10n.familyUnknownErrorMessage;
    }
    return switch (error.reason) {
      HouseholdFailureReason.unavailable =>
        l10n.familyFirebaseUnavailableMessage,
      HouseholdFailureReason.cloudIdentityRequired =>
        l10n.familyCloudIdentityRequiredMessage,
      HouseholdFailureReason.invalidInvite => l10n.familyInviteInvalidMessage,
      HouseholdFailureReason.expiredInvite => l10n.familyInviteExpiredMessage,
      HouseholdFailureReason.usedInvite => l10n.familyInviteUsedMessage,
      HouseholdFailureReason.revokedInvite => l10n.familyInviteRevokedMessage,
      HouseholdFailureReason.permissionDenied =>
        l10n.familyPermissionDeniedMessage,
      HouseholdFailureReason.alreadyInHousehold =>
        l10n.familyAlreadyJoinedMessage,
      HouseholdFailureReason.notFound => l10n.familyNotFoundMessage,
    };
  }

  void _showError(BuildContext context, Object error) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_householdError(l10n, error))));
  }

  Future<void> _enableCloudIdentity(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).enableCloudIdentity();
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _createHousehold(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.familyCreateDialogTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: l10n.familyHouseholdNameFieldLabel,
          ),
          onSubmitted: (value) {
            final normalized = value.trim();
            if (normalized.isNotEmpty) {
              Navigator.of(dialogContext).pop(normalized);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.accountDialogCancel),
          ),
          FilledButton(
            onPressed: () {
              final normalized = controller.text.trim();
              if (normalized.isNotEmpty) {
                Navigator.of(dialogContext).pop(normalized);
              }
            },
            child: Text(l10n.familyCreateAction),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !context.mounted) return;
    try {
      await ref
          .read(householdControllerProvider.notifier)
          .createHousehold(name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.familyCreatedSnackbar(name))),
        );
      }
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _joinHousehold(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.familyJoinDialogTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l10n.familyInviteCodeFieldLabel,
          ),
          onSubmitted: (value) {
            final normalized = value.trim();
            if (normalized.isNotEmpty) {
              Navigator.of(dialogContext).pop(normalized);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.accountDialogCancel),
          ),
          FilledButton(
            onPressed: () {
              final normalized = controller.text.trim();
              if (normalized.isNotEmpty) {
                Navigator.of(dialogContext).pop(normalized);
              }
            },
            child: Text(l10n.familyJoinAction),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code == null || !context.mounted) return;
    try {
      final household = await ref
          .read(householdControllerProvider.notifier)
          .acceptInvite(code);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.familyJoinedSnackbar(household.name))),
        );
      }
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _createInvite(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final invite = await ref
          .read(householdControllerProvider.notifier)
          .createInvite();
      if (!context.mounted) return;
      final shouldRevoke = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.familyInviteCreatedTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.familyInviteCreatedDescription),
              SizedBox(height: 12.h),
              SelectableText(
                invite.id,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 8.h),
              Text(
                l10n.familyInviteExpiresAt(
                  MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(invite.expiresAt.toLocal()),
                ),
                style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.familyRevokeInviteAction),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.familyInviteDoneAction),
            ),
          ],
        ),
      );
      if (shouldRevoke == true) {
        await ref
            .read(householdControllerProvider.notifier)
            .revokeInvite(invite.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.familyInviteRevokedSnackbar)),
          );
        }
      }
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  List<Widget> _cloudCollaborationSection(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AuthSession? session,
    AsyncValue<HouseholdSnapshot?> householdAsync,
  ) {
    if (!FirebaseRuntime.isAvailable) {
      return [
        _CloudInfoCard(
          icon: Icons.cloud_off_outlined,
          title: l10n.familyCloudCollaborationTitle,
          message: l10n.familyFirebaseUnavailableMessage,
        ),
      ];
    }
    if (session?.uid == null) {
      return [
        _CloudInfoCard(
          icon: Icons.cloud_outlined,
          title: l10n.familyCloudCollaborationTitle,
          message: l10n.familyCloudIdentityRequiredMessage,
          actionLabel: l10n.familyEnableCloudIdentityAction,
          onAction: () => _enableCloudIdentity(context, ref),
        ),
      ];
    }
    return householdAsync.when(
      loading: () => [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ],
      error: (error, stackTrace) => [
        _CloudInfoCard(
          icon: Icons.cloud_off_outlined,
          title: l10n.familyCloudCollaborationTitle,
          message: _householdError(l10n, error),
        ),
      ],
      data: (snapshot) {
        if (snapshot == null) {
          return [
            _CloudInfoCard(
              icon: Icons.group_add_outlined,
              title: l10n.familyNoHouseholdTitle,
              message: l10n.familyNoHouseholdMessage,
              actionLabel: l10n.familyCreateAction,
              onAction: () => _createHousehold(context, ref),
              secondaryActionLabel: l10n.familyJoinAction,
              onSecondaryAction: () => _joinHousehold(context, ref),
            ),
          ];
        }
        return [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snapshot.household.name,
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    l10n.familyMemberCount(snapshot.members.length),
                    style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                  ),
                  SizedBox(height: 12.h),
                  if (snapshot.canManageMembers)
                    FilledButton.tonalIcon(
                      onPressed: () => _createInvite(context, ref),
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      label: Text(l10n.familyCreateInviteAction),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(2.w, 18.h, 2.w, 8.h),
            child: Text(
              l10n.familyMembersTitle,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (
                  var index = 0;
                  index < snapshot.members.length;
                  index++
                ) ...[
                  if (index > 0) const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(
                      snapshot.members[index].displayName ??
                          snapshot.members[index].uid,
                    ),
                    subtitle: Text(
                      snapshot.members[index].role == HouseholdRole.owner
                          ? l10n.familyRoleOwner
                          : l10n.familyRoleMember,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);
    final session = ref.watch(authControllerProvider).value;
    final householdAsync = ref.watch(householdControllerProvider);
    final activeHouseholdId = householdAsync.value?.household.id;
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
            .where(
              (account) =>
                  account.ownerType == AccountOwnerType.shared &&
                  (account.ownerUid == null ||
                      account.ownerUid == activeHouseholdId),
            )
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
            ..._cloudCollaborationSection(
              context,
              ref,
              l10n,
              session,
              householdAsync,
            ),
            SizedBox(height: 12.h),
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

class _CloudInfoCard extends StatelessWidget {
  const _CloudInfoCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    title,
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
              message,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12.sp,
                height: 1.5,
              ),
            ),
            if (actionLabel != null || secondaryActionLabel != null) ...[
              SizedBox(height: 12.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  if (actionLabel != null)
                    FilledButton.tonal(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                  if (secondaryActionLabel != null)
                    TextButton(
                      onPressed: onSecondaryAction,
                      child: Text(secondaryActionLabel!),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
