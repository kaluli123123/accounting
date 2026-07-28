import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../households/application/household_controller.dart';
import '../application/account_providers.dart';
import '../domain/account.dart';
import 'account_display_name.dart';

/// 账户管理页：展示账户列表(名称/类型/余额)，支持新增账户，点击账户余额
/// 可以手动修改(联动生成审计记录，见 `BalanceAdjustment`)。
class AccountManagementPage extends ConsumerWidget {
  const AccountManagementPage({super.key});

  String _kindLabel(AppLocalizations l10n, AccountKind kind) {
    switch (kind) {
      case AccountKind.cash:
        return l10n.accountKindLabelCash;
      case AccountKind.checking:
        return l10n.accountKindLabelChecking;
      case AccountKind.creditCard:
        return l10n.accountKindLabelCreditCard;
    }
  }

  Future<void> _handleAddAccount(
    BuildContext context,
    WidgetRef ref, {
    required String? householdId,
    required String? personalUid,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<_NewAccountInput>(
      context: context,
      builder: (dialogContext) =>
          _AddAccountDialog(l10n: l10n, hasCloudHousehold: householdId != null),
    );
    if (result == null) return;

    await ref
        .read(accountListProvider.notifier)
        .createAccount(
          name: result.name,
          kind: result.kind,
          currencyCode: result.currencyCode,
          initialBalance: result.initialBalance,
          ownerType: result.ownerType,
          ownerUid: result.ownerType == AccountOwnerType.shared
              ? householdId
              : personalUid,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.accountAddedSnackbar(result.name))),
    );
  }

  Future<void> _handleChangeOwnership(
    BuildContext context,
    WidgetRef ref,
    Account account,
    String? householdId,
    String? personalUid,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final ownerType = await showDialog<AccountOwnerType>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.accountOwnershipDialogTitle),
        children: [
          for (final value in AccountOwnerType.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(value),
              child: Row(
                children: [
                  Icon(
                    value == account.ownerType
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  SizedBox(width: 12.w),
                  Text(_ownerLabel(l10n, value)),
                ],
              ),
            ),
        ],
      ),
    );
    if (ownerType == null) return;
    final ownerUid = ownerType == AccountOwnerType.shared
        ? householdId
        : personalUid;
    if (ownerType == account.ownerType && ownerUid == account.ownerUid) return;

    await ref
        .read(accountListProvider.notifier)
        .setOwnerType(
          accountId: account.id,
          ownerType: ownerType,
          ownerUid: ownerUid,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.accountOwnershipUpdatedSnackbar(
            accountDisplayName(l10n, account),
            _ownerLabel(l10n, ownerType),
          ),
        ),
      ),
    );
  }

  String _ownerLabel(AppLocalizations l10n, AccountOwnerType ownerType) {
    return switch (ownerType) {
      AccountOwnerType.individual => l10n.accountOwnerIndividualLabel,
      AccountOwnerType.shared => l10n.accountOwnerSharedLabel,
    };
  }

  Future<void> _handleEditBalance(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final input = await showDialog<_BalanceAdjustmentInput>(
      context: context,
      builder: (dialogContext) =>
          _EditBalanceDialog(l10n: l10n, account: account),
    );
    if (input == null) return;

    final session = ref.read(authControllerProvider).value;
    final operatorLabel = session == null
        ? l10n.accountUnknownOperatorLabel
        : session.isAnonymous
        ? l10n.accountLocalOperatorLabel
        : session.label.isEmpty
        ? l10n.accountUnknownOperatorLabel
        : session.label;
    await ref
        .read(accountListProvider.notifier)
        .adjustBalance(
          accountId: account.id,
          newBalance: input.newBalance,
          operatorLabel: operatorLabel,
          operatorUid: session?.uid,
          note: input.note,
        );
    if (!context.mounted) return;
    final formattedBalance = NumberFormat.simpleCurrency(
      name: account.currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(input.newBalance);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.accountBalanceUpdatedSnackbar(
            accountDisplayName(l10n, account),
            formattedBalance,
          ),
        ),
      ),
    );
  }

  /// 二次确认后归档账户；历史流水保留，活动账户流会自动移除该账户。
  Future<void> _handleArchiveAccount(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final name = accountDisplayName(l10n, account);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.accountArchiveConfirmTitle),
        content: Text(l10n.accountArchiveConfirmMessage(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.accountDialogCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.accountArchiveAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(accountListProvider.notifier).archiveAccount(account.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.accountArchivedSnackbar(name))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);
    final session = ref.watch(authControllerProvider).value;
    final householdId = ref
        .watch(householdControllerProvider)
        .value
        ?.household
        .id;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountManagementPageTitle)),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) =>
            Center(child: Text(l10n.accountLoadErrorMessage(e.toString()))),
        data: (accounts) => Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: accounts.isEmpty
                    ? Center(
                        child: Text(
                          l10n.accountEmptyStateMessage,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: accounts.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 10.h),
                        itemBuilder: (context, index) {
                          final account = accounts[index];
                          return Card(
                            child: ListTile(
                              title: Text(
                                accountDisplayName(l10n, account),
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                l10n.accountKindAndOwner(
                                  _kindLabel(l10n, account.kind),
                                  _ownerLabel(l10n, account.ownerType),
                                ),
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.sp,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    NumberFormat.simpleCurrency(
                                      name: account.currencyCode,
                                      locale: Localizations.localeOf(
                                        context,
                                      ).toLanguageTag(),
                                    ).format(account.balance),
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  PopupMenuButton<_AccountAction>(
                                    tooltip: l10n.accountActionsTooltip,
                                    onSelected: (action) {
                                      switch (action) {
                                        case _AccountAction.changeOwnership:
                                          _handleChangeOwnership(
                                            context,
                                            ref,
                                            account,
                                            householdId,
                                            session?.uid,
                                          );
                                        case _AccountAction.adjustBalance:
                                          _handleEditBalance(
                                            context,
                                            ref,
                                            account,
                                          );
                                        case _AccountAction.archive:
                                          _handleArchiveAccount(
                                            context,
                                            ref,
                                            account,
                                          );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: _AccountAction.changeOwnership,
                                        child: Text(
                                          l10n.accountChangeOwnershipAction,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: _AccountAction.adjustBalance,
                                        child: Text(
                                          l10n.accountAdjustBalanceAction,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: _AccountAction.archive,
                                        child: Text(l10n.accountArchiveAction),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              SizedBox(height: 12.h),
              FilledButton.tonal(
                onPressed: () => _handleAddAccount(
                  context,
                  ref,
                  householdId: householdId,
                  personalUid: session?.uid,
                ),
                child: Text(
                  l10n.accountAddButtonLabel,
                  style: TextStyle(fontSize: 13.sp),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewAccountInput {
  const _NewAccountInput({
    required this.name,
    required this.kind,
    required this.currencyCode,
    required this.initialBalance,
    required this.ownerType,
  });
  final String name;
  final AccountKind kind;
  final String currencyCode;
  final double initialBalance;
  final AccountOwnerType ownerType;
}

/// 新增账户弹窗：收集名称、类型、账户归属和可选初始余额。
class _AddAccountDialog extends StatefulWidget {
  const _AddAccountDialog({
    required this.l10n,
    required this.hasCloudHousehold,
  });
  final AppLocalizations l10n;
  final bool hasCloudHousehold;

  @override
  State<_AddAccountDialog> createState() => _AddAccountDialogState();
}

class _AddAccountDialogState extends State<_AddAccountDialog> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  AccountKind _kind = AccountKind.cash;
  AccountOwnerType _ownerType = AccountOwnerType.individual;
  String _currencyCode = 'CNY';

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = widget.l10n;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.accountNameRequiredError)));
      return;
    }
    final balanceText = _balanceController.text.trim();
    final initialBalance = balanceText.isEmpty
        ? 0.0
        : double.tryParse(balanceText);
    if (initialBalance == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.accountInitialBalanceInvalidError)),
      );
      return;
    }
    Navigator.of(context).pop(
      _NewAccountInput(
        name: name,
        kind: _kind,
        currencyCode: _currencyCode,
        initialBalance: initialBalance,
        ownerType: _ownerType,
      ),
    );
  }

  String _ownerLabel(AccountOwnerType ownerType) {
    return switch (ownerType) {
      AccountOwnerType.individual => widget.l10n.accountOwnerIndividualLabel,
      AccountOwnerType.shared => widget.l10n.accountOwnerSharedLabel,
    };
  }

  String _kindLabel(AccountKind kind) {
    switch (kind) {
      case AccountKind.cash:
        return widget.l10n.accountKindLabelCash;
      case AccountKind.checking:
        return widget.l10n.accountKindLabelChecking;
      case AccountKind.creditCard:
        return widget.l10n.accountKindLabelCreditCard;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.accountAddDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.accountNameFieldHint),
          ),
          SizedBox(height: 12.h),
          SegmentedButton<AccountKind>(
            segments: [
              for (final kind in AccountKind.values)
                ButtonSegment(value: kind, label: Text(_kindLabel(kind))),
            ],
            selected: {_kind},
            onSelectionChanged: (selection) =>
                setState(() => _kind = selection.first),
          ),
          SizedBox(height: 12.h),
          Text(
            l10n.accountOwnershipFieldLabel,
            style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
          ),
          SizedBox(height: 6.h),
          SegmentedButton<AccountOwnerType>(
            segments: [
              for (final ownerType in AccountOwnerType.values)
                ButtonSegment(
                  value: ownerType,
                  label: Text(_ownerLabel(ownerType)),
                ),
            ],
            selected: {_ownerType},
            onSelectionChanged: (selection) {
              setState(() => _ownerType = selection.first);
            },
          ),
          if (!widget.hasCloudHousehold) ...[
            SizedBox(height: 6.h),
            Text(
              l10n.accountSharedOfflineMessage,
              style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
            ),
          ],
          SizedBox(height: 12.h),
          DropdownButtonFormField<String>(
            initialValue: _currencyCode,
            decoration: InputDecoration(
              labelText: l10n.accountCurrencyFieldLabel,
            ),
            items: const ['CNY', 'USD', 'EUR', 'GBP']
                .map((code) => DropdownMenuItem(value: code, child: Text(code)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _currencyCode = value);
            },
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _balanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: l10n.accountInitialBalanceFieldHint,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.accountDialogCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.accountDialogAdd)),
      ],
    );
  }
}

class _BalanceAdjustmentInput {
  const _BalanceAdjustmentInput({required this.newBalance, this.note});

  final double newBalance;
  final String? note;
}

/// 修改余额弹窗：输入新余额和可选审计原因，余额允许为负但必须是有限数值。
class _EditBalanceDialog extends StatefulWidget {
  const _EditBalanceDialog({required this.l10n, required this.account});
  final AppLocalizations l10n;
  final Account account;

  @override
  State<_EditBalanceDialog> createState() => _EditBalanceDialogState();
}

class _EditBalanceDialogState extends State<_EditBalanceDialog> {
  late final _balanceController = TextEditingController(
    text: widget.account.balance.toStringAsFixed(2),
  );
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _balanceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = widget.l10n;
    final value = double.tryParse(_balanceController.text.trim());
    if (value == null || !value.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.accountInitialBalanceInvalidError)),
      );
      return;
    }
    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      _BalanceAdjustmentInput(
        newBalance: value,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.accountAdjustBalanceDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _balanceController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              hintText: l10n.accountNewBalanceFieldHint,
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: l10n.accountBalanceNoteFieldHint,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.accountDialogCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.accountDialogSave)),
      ],
    );
  }
}

enum _AccountAction { changeOwnership, adjustBalance, archive }
