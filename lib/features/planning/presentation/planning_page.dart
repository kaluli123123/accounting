import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_display_name.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/entry_sheet.dart';
import '../application/planning_providers.dart';
import '../domain/cash_flow_rule.dart';
import '../domain/transaction_template.dart';
import 'planning_form_dialogs.dart';

/// 管理记账模板与现金流计划；两类数据都只辅助用户，不自动写正式流水。
class PlanningPage extends ConsumerWidget {
  const PlanningPage({super.key, this.initialTab = 0});

  final int initialTab;

  Future<void> _addTemplate(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Category> categories,
  ) async {
    final draft = await showTemplateFormDialog(
      context,
      accounts: accounts,
      categories: categories,
    );
    if (draft == null) return;
    if (!context.mounted) return;
    await _perform(
      context,
      () => ref.read(transactionTemplateListProvider.notifier).create(draft),
    );
  }

  Future<void> _editTemplate(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Category> categories,
    TransactionTemplate template,
  ) async {
    final draft = await showTemplateFormDialog(
      context,
      accounts: accounts,
      categories: categories,
      existing: template,
    );
    if (draft == null) return;
    if (!context.mounted) return;
    await _perform(
      context,
      () => ref
          .read(transactionTemplateListProvider.notifier)
          .edit(template.id, draft),
    );
  }

  Future<void> _addRule(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Category> categories,
  ) async {
    final draft = await showCashFlowRuleFormDialog(
      context,
      accounts: accounts,
      categories: categories,
    );
    if (draft == null) return;
    if (!context.mounted) return;
    await _perform(
      context,
      () => ref.read(cashFlowRuleListProvider.notifier).create(draft),
    );
  }

  Future<void> _editRule(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    List<Category> categories,
    CashFlowRule rule,
  ) async {
    final draft = await showCashFlowRuleFormDialog(
      context,
      accounts: accounts,
      categories: categories,
      existing: rule,
    );
    if (draft == null) return;
    if (!context.mounted) return;
    await _perform(
      context,
      () => ref.read(cashFlowRuleListProvider.notifier).edit(rule.id, draft),
    );
  }

  Future<void> _perform(
    BuildContext context,
    Future<void> Function() operation,
  ) async {
    try {
      await operation();
    } on Object catch (error) {
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.planningOperationFailed(error.toString()))),
      );
    }
  }

  Future<void> _useTemplate(
    BuildContext context,
    TransactionTemplate template,
    Map<String, String> categoryNames,
  ) {
    return showEntrySheet(
      context,
      prefill: TransactionPrefill(
        type: template.type,
        amount: template.amount,
        currencyCode: template.currencyCode,
        categoryId: template.categoryId,
        categoryLabel: categoryNames[template.categoryId],
        accountId: template.accountId,
        fromAccountId: template.fromAccountId,
        toAccountId: template.toAccountId,
        merchant: template.merchant,
        note: template.note,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final accounts = accountsAsync.value;
    final categories = categoriesAsync.value;
    if (accounts == null || categories == null) {
      final error = accountsAsync.error ?? categoriesAsync.error;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.planningPageTitle)),
        body: error == null
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: Text(l10n.planningOperationFailed(error.toString())),
              ),
      );
    }
    final categoryNames = {
      for (final category in categories)
        category.id: categoryDisplayName(l10n, category),
    };
    final accountNames = {
      for (final account in accounts)
        account.id: accountDisplayName(l10n, account),
    };

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.planningPageTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.planningTemplatesTab),
              Tab(text: l10n.planningRulesTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _TemplateList(
              accounts: accounts,
              categories: categories,
              categoryNames: categoryNames,
              accountNames: accountNames,
              onAdd: () => _addTemplate(context, ref, accounts, categories),
              onEdit: (template) =>
                  _editTemplate(context, ref, accounts, categories, template),
              onUse: (template) =>
                  _useTemplate(context, template, categoryNames),
              onActiveChanged: (template, value) => _perform(
                context,
                () => ref
                    .read(transactionTemplateListProvider.notifier)
                    .setActive(template.id, value),
              ),
            ),
            _RuleList(
              accounts: accounts,
              categories: categories,
              categoryNames: categoryNames,
              accountNames: accountNames,
              onAdd: () => _addRule(context, ref, accounts, categories),
              onEdit: (rule) =>
                  _editRule(context, ref, accounts, categories, rule),
              onActiveChanged: (rule, value) => _perform(
                context,
                () => ref
                    .read(cashFlowRuleListProvider.notifier)
                    .setActive(rule.id, value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateList extends ConsumerWidget {
  const _TemplateList({
    required this.accounts,
    required this.categories,
    required this.categoryNames,
    required this.accountNames,
    required this.onAdd,
    required this.onEdit,
    required this.onUse,
    required this.onActiveChanged,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final Map<String, String> categoryNames;
  final Map<String, String> accountNames;
  final VoidCallback onAdd;
  final ValueChanged<TransactionTemplate> onEdit;
  final ValueChanged<TransactionTemplate> onUse;
  final void Function(TransactionTemplate, bool) onActiveChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(transactionTemplateListProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Text(l10n.planningOperationFailed(error.toString())),
          ),
          data: (templates) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.templateExplanation),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: accounts.isEmpty || categories.isEmpty
                    ? null
                    : onAdd,
                icon: const Icon(Icons.add),
                label: Text(l10n.templateAddButton),
              ),
              const SizedBox(height: 12),
              if (templates.isEmpty)
                _EmptyCard(message: l10n.templateEmptyMessage)
              else
                for (final template in templates)
                  Card(
                    child: ListTile(
                      title: Text(template.name),
                      subtitle: Text(
                        l10n.templateDetailLine(
                          _typeLabel(l10n, template.type),
                          _accountSummary(template, accountNames),
                          _formatAmount(
                            context,
                            template.currencyCode,
                            template.amount,
                          ),
                        ),
                      ),
                      leading: Switch(
                        value: template.isActive,
                        onChanged: (value) => onActiveChanged(template, value),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: l10n.planningEditTooltip,
                            onPressed: () => onEdit(template),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: l10n.templateUseButton,
                            onPressed: template.isActive
                                ? () => onUse(template)
                                : null,
                            icon: const Icon(Icons.play_arrow_outlined),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        );
  }
}

class _RuleList extends ConsumerWidget {
  const _RuleList({
    required this.accounts,
    required this.categories,
    required this.categoryNames,
    required this.accountNames,
    required this.onAdd,
    required this.onEdit,
    required this.onActiveChanged,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final Map<String, String> categoryNames;
  final Map<String, String> accountNames;
  final VoidCallback onAdd;
  final ValueChanged<CashFlowRule> onEdit;
  final void Function(CashFlowRule, bool) onActiveChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(cashFlowRuleListProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Text(l10n.planningOperationFailed(error.toString())),
          ),
          data: (rules) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.cashFlowRuleExplanation),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: accounts.isEmpty || categories.isEmpty
                    ? null
                    : onAdd,
                icon: const Icon(Icons.add),
                label: Text(l10n.cashFlowRuleAddButton),
              ),
              const SizedBox(height: 12),
              if (rules.isEmpty)
                _EmptyCard(message: l10n.cashFlowRuleEmptyMessage)
              else
                for (final rule in rules)
                  Card(
                    child: ListTile(
                      title: Text(rule.name),
                      subtitle: Text(
                        l10n.cashFlowRuleDetailLine(
                          _typeLabel(l10n, rule.type),
                          _frequencyLabel(l10n, rule.frequency),
                          MaterialLocalizations.of(
                            context,
                          ).formatShortDate(rule.startDate),
                          _formatAmount(
                            context,
                            rule.currencyCode,
                            rule.amount,
                          ),
                        ),
                      ),
                      leading: Switch(
                        value: rule.isActive,
                        onChanged: (value) => onActiveChanged(rule, value),
                      ),
                      trailing: IconButton(
                        tooltip: l10n.planningEditTooltip,
                        onPressed: () => onEdit(rule),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  ),
            ],
          ),
        );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

String _accountSummary(
  TransactionTemplate template,
  Map<String, String> accountNames,
) {
  if (template.type == TransactionType.transfer) {
    return '${accountNames[template.fromAccountId] ?? '-'} -> '
        '${accountNames[template.toAccountId] ?? '-'}';
  }
  return accountNames[template.accountId] ?? '-';
}

String _formatAmount(BuildContext context, String currencyCode, double amount) {
  return NumberFormat.simpleCurrency(
    name: currencyCode,
    locale: Localizations.localeOf(context).toLanguageTag(),
  ).format(amount);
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
