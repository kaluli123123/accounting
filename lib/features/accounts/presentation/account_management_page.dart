import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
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

  Future<void> _handleAddAccount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<_NewAccountInput>(
      context: context,
      builder: (dialogContext) => _AddAccountDialog(l10n: l10n),
    );
    if (result == null) return;

    await ref
        .read(accountListProvider.notifier)
        .createAccount(
          name: result.name,
          kind: result.kind,
          currencyCode: 'CNY',
          initialBalance: result.initialBalance,
          ownerType: result.ownerType,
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
    if (ownerType == null || ownerType == account.ownerType) return;

    await ref
        .read(accountListProvider.notifier)
        .setOwnerType(accountId: account.id, ownerType: ownerType);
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
    final newBalance = await showDialog<double>(
      context: context,
      builder: (dialogContext) =>
          _EditBalanceDialog(l10n: l10n, account: account),
    );
    if (newBalance == null) return;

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
          newBalance: newBalance,
          operatorLabel: operatorLabel,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.accountBalanceUpdatedSnackbar(
            accountDisplayName(l10n, account),
            newBalance.toStringAsFixed(2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);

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
                              onTap: () =>
                                  _handleChangeOwnership(context, ref, account),
                              trailing: InkWell(
                                onTap: () =>
                                    _handleEditBalance(context, ref, account),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 8.h,
                                    horizontal: 4.w,
                                  ),
                                  child: Text(
                                    '¥ ${account.balance.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              SizedBox(height: 12.h),
              FilledButton.tonal(
                onPressed: () => _handleAddAccount(context, ref),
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
    required this.initialBalance,
    required this.ownerType,
  });
  final String name;
  final AccountKind kind;
  final double initialBalance;
  final AccountOwnerType ownerType;
}

/// 新增账户弹窗：收集名称、类型、账户归属和可选初始余额。
class _AddAccountDialog extends StatefulWidget {
  const _AddAccountDialog({required this.l10n});
  final AppLocalizations l10n;

  @override
  State<_AddAccountDialog> createState() => _AddAccountDialogState();
}

class _AddAccountDialogState extends State<_AddAccountDialog> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  AccountKind _kind = AccountKind.cash;
  AccountOwnerType _ownerType = AccountOwnerType.individual;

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

/// 修改余额弹窗：显示当前余额，输入新余额，校验非负且可解析成数字。
class _EditBalanceDialog extends StatefulWidget {
  const _EditBalanceDialog({required this.l10n, required this.account});
  final AppLocalizations l10n;
  final Account account;

  @override
  State<_EditBalanceDialog> createState() => _EditBalanceDialogState();
}

class _EditBalanceDialogState extends State<_EditBalanceDialog> {
  late final _controller = TextEditingController(
    text: widget.account.balance.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = widget.l10n;
    final value = double.tryParse(_controller.text.trim());
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.accountInitialBalanceInvalidError)),
      );
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.accountAdjustBalanceDialogTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(hintText: l10n.accountNewBalanceFieldHint),
        onSubmitted: (_) => _submit(),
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
