import 'package:flutter/material.dart';

import '../../../core/categories/domain/category.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_display_name.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/cash_flow_rule.dart';
import '../domain/transaction_template.dart';

/// 打开模板编辑表单；所有必填项在返回领域草稿前完成校验。
Future<TransactionTemplateDraft?> showTemplateFormDialog(
  BuildContext context, {
  required List<Account> accounts,
  required List<Category> categories,
  TransactionTemplate? existing,
}) {
  return showDialog<TransactionTemplateDraft>(
    context: context,
    builder: (dialogContext) => _TemplateFormDialog(
      accounts: accounts,
      categories: categories,
      existing: existing,
    ),
  );
}

/// 打开现金流计划编辑表单；计划只返回预测规则，不生成正式交易。
Future<CashFlowRuleDraft?> showCashFlowRuleFormDialog(
  BuildContext context, {
  required List<Account> accounts,
  required List<Category> categories,
  CashFlowRule? existing,
}) {
  return showDialog<CashFlowRuleDraft>(
    context: context,
    builder: (dialogContext) => _CashFlowRuleFormDialog(
      accounts: accounts,
      categories: categories,
      existing: existing,
    ),
  );
}

class _TemplateFormDialog extends StatefulWidget {
  const _TemplateFormDialog({
    required this.accounts,
    required this.categories,
    this.existing,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final TransactionTemplate? existing;

  @override
  State<_TemplateFormDialog> createState() => _TemplateFormDialogState();
}

class _TemplateFormDialogState extends State<_TemplateFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  String? _categoryId;
  String? _accountId;
  String? _fromAccountId;
  String? _toAccountId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(2),
    );
    _merchantController = TextEditingController(text: existing?.merchant ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
    _type = existing?.type ?? TransactionType.expense;
    _categoryId = existing?.categoryId;
    _accountId = existing?.accountId;
    _fromAccountId = existing?.fromAccountId;
    _toAccountId = existing?.toAccountId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (name.isEmpty || amount == null || amount <= 0) {
      _notify(l10n.planningRequiredFieldsError);
      return;
    }
    String? currencyCode;
    if (_type == TransactionType.transfer) {
      if (_fromAccountId == null ||
          _toAccountId == null ||
          _fromAccountId == _toAccountId) {
        _notify(l10n.entrySameAccountError);
        return;
      }
      final from = _accountById(_fromAccountId);
      final to = _accountById(_toAccountId);
      if (from == null || to == null) {
        _notify(l10n.entryAccountRequiredError);
        return;
      }
      if (from.currencyCode != to.currencyCode) {
        _notify(l10n.planningTransferCurrencyMismatchError);
        return;
      }
      currencyCode = from.currencyCode;
    } else {
      final account = _accountById(_accountId);
      if (account == null) {
        _notify(l10n.entryAccountRequiredError);
        return;
      }
      if (_categoryId == null) {
        _notify(l10n.entryCategoryRequiredError);
        return;
      }
      currencyCode = account.currencyCode;
    }

    Navigator.of(context).pop(
      TransactionTemplateDraft(
        name: name,
        type: _type,
        amount: amount,
        currencyCode: currencyCode,
        categoryId: _type == TransactionType.transfer ? null : _categoryId,
        accountId: _type == TransactionType.transfer ? null : _accountId,
        fromAccountId: _type == TransactionType.transfer
            ? _fromAccountId
            : null,
        toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
        merchant: _merchantController.text,
        note: _noteController.text,
      ),
    );
  }

  Account? _accountById(String? id) {
    for (final account in widget.accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  void _notify(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTransfer = _type == TransactionType.transfer;
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l10n.templateAddDialogTitle
            : l10n.templateEditDialogTitle,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.planningNameFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TransactionType>(
                initialValue: _type,
                decoration: InputDecoration(
                  labelText: l10n.planningTypeFieldLabel,
                ),
                items: [
                  for (final type in const [
                    TransactionType.expense,
                    TransactionType.income,
                    TransactionType.transfer,
                  ])
                    DropdownMenuItem(
                      value: type,
                      child: Text(_typeLabel(l10n, type)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.planningAmountFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              if (!isTransfer) ...[
                _AccountDropdown(
                  accounts: widget.accounts,
                  value: _accountId,
                  label: l10n.planningAccountFieldLabel,
                  onChanged: (value) => setState(() => _accountId = value),
                ),
                const SizedBox(height: 12),
                _CategoryDropdown(
                  categories: widget.categories,
                  value: _categoryId,
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
              ] else ...[
                _AccountDropdown(
                  accounts: widget.accounts,
                  value: _fromAccountId,
                  label: l10n.planningFromAccountFieldLabel,
                  onChanged: (value) => setState(() => _fromAccountId = value),
                ),
                const SizedBox(height: 12),
                _AccountDropdown(
                  accounts: widget.accounts,
                  value: _toAccountId,
                  label: l10n.planningToAccountFieldLabel,
                  onChanged: (value) => setState(() => _toAccountId = value),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _merchantController,
                decoration: InputDecoration(
                  labelText: l10n.planningMerchantFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: l10n.planningNoteFieldLabel,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.categoryDialogCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.accountDialogSave)),
      ],
    );
  }
}

class _CashFlowRuleFormDialog extends StatefulWidget {
  const _CashFlowRuleFormDialog({
    required this.accounts,
    required this.categories,
    this.existing,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final CashFlowRule? existing;

  @override
  State<_CashFlowRuleFormDialog> createState() =>
      _CashFlowRuleFormDialogState();
}

class _CashFlowRuleFormDialogState extends State<_CashFlowRuleFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  late CashFlowFrequency _frequency;
  late DateTime _startDate;
  String? _accountId;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(2),
    );
    _merchantController = TextEditingController(text: existing?.merchant ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
    _type = existing?.type ?? TransactionType.expense;
    _frequency = existing?.frequency ?? CashFlowFrequency.monthly;
    _startDate = existing?.startDate ?? DateTime.now();
    _accountId = existing?.accountId;
    _categoryId = existing?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (selected != null) setState(() => _startDate = selected);
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    final account = _accountById(_accountId);
    if (name.isEmpty ||
        amount == null ||
        amount <= 0 ||
        account == null ||
        _categoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.planningRequiredFieldsError)));
      return;
    }
    Navigator.pop(
      context,
      CashFlowRuleDraft(
        name: name,
        type: _type,
        amount: amount,
        currencyCode: account.currencyCode,
        accountId: account.id,
        categoryId: _categoryId!,
        frequency: _frequency,
        startDate: _startDate,
        merchant: _merchantController.text,
        note: _noteController.text,
      ),
    );
  }

  Account? _accountById(String? id) {
    for (final account in widget.accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l10n.cashFlowRuleAddDialogTitle
            : l10n.cashFlowRuleEditDialogTitle,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.planningNameFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TransactionType>(
                initialValue: _type,
                decoration: InputDecoration(
                  labelText: l10n.planningTypeFieldLabel,
                ),
                items: [
                  for (final type in const [
                    TransactionType.expense,
                    TransactionType.income,
                  ])
                    DropdownMenuItem(
                      value: type,
                      child: Text(_typeLabel(l10n, type)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.planningAmountFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              _AccountDropdown(
                accounts: widget.accounts,
                value: _accountId,
                label: l10n.planningAccountFieldLabel,
                onChanged: (value) => setState(() => _accountId = value),
              ),
              const SizedBox(height: 12),
              _CategoryDropdown(
                categories: widget.categories,
                value: _categoryId,
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CashFlowFrequency>(
                initialValue: _frequency,
                decoration: InputDecoration(
                  labelText: l10n.planningFrequencyFieldLabel,
                ),
                items: [
                  for (final frequency in CashFlowFrequency.values)
                    DropdownMenuItem(
                      value: frequency,
                      child: Text(_frequencyLabel(l10n, frequency)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _frequency = value);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.planningStartDateFieldLabel),
                subtitle: Text(
                  MaterialLocalizations.of(context).formatShortDate(_startDate),
                ),
                trailing: const Icon(Icons.calendar_month_outlined),
                onTap: _pickDate,
              ),
              TextField(
                controller: _merchantController,
                decoration: InputDecoration(
                  labelText: l10n.planningMerchantFieldLabel,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: l10n.planningNoteFieldLabel,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.categoryDialogCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.accountDialogSave)),
      ],
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  const _AccountDropdown({
    required this.accounts,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final List<Account> accounts;
  final String? value;
  final String label;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<String>(
      initialValue: accounts.any((account) => account.id == value)
          ? value
          : null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              '${accountDisplayName(l10n, account)} (${account.currencyCode})',
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  final List<Category> categories;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<String>(
      initialValue: categories.any((category) => category.id == value)
          ? value
          : null,
      decoration: InputDecoration(labelText: l10n.planningCategoryFieldLabel),
      items: [
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Text(categoryDisplayName(l10n, category)),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

String _typeLabel(AppLocalizations l10n, TransactionType type) {
  return switch (type) {
    TransactionType.expense => l10n.transactionTypeExpenseLabel,
    TransactionType.income => l10n.transactionTypeIncomeLabel,
    TransactionType.transfer => l10n.transactionTypeTransferLabel,
    TransactionType.balanceAdjustment =>
      l10n.transactionTypeBalanceAdjustmentLabel,
  };
}

String _frequencyLabel(AppLocalizations l10n, CashFlowFrequency frequency) {
  return switch (frequency) {
    CashFlowFrequency.once => l10n.cashFlowFrequencyOnce,
    CashFlowFrequency.weekly => l10n.cashFlowFrequencyWeekly,
    CashFlowFrequency.monthly => l10n.cashFlowFrequencyMonthly,
    CashFlowFrequency.yearly => l10n.cashFlowFrequencyYearly,
  };
}
