import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../planning/application/planning_providers.dart';
import '../../planning/domain/cash_flow_forecast.dart';
import '../../transactions/domain/transaction.dart';
import '../application/budget_providers.dart';
import 'budget_category_picker.dart';

/// 预算页：本月分类预算，以及由真实账户余额和计划规则生成的 30 天预测。
class BudgetPage extends ConsumerWidget {
  const BudgetPage({super.key});

  Future<void> _handleAddBudget(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final category = await showBudgetCategoryPicker(context);
    if (category == null) return;
    if (!context.mounted) return;

    final input = await _promptBudgetInput(
      context,
      title: l10n.budgetAddDialogTitle,
    );
    if (input == null) return;

    await ref
        .read(budgetListProvider.notifier)
        .createBudget(
          categoryId: category.id,
          amountLimit: input.amount,
          currencyCode: input.currencyCode,
        );
  }

  Future<void> _handleEditBudget(
    BuildContext context,
    WidgetRef ref,
    BudgetWithSpent item,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final input = await _promptBudgetInput(
      context,
      title: l10n.budgetEditDialogTitle,
      initialValue: item.budget.amountLimit,
      initialCurrencyCode: item.budget.currencyCode,
    );
    if (input == null) return;
    await ref
        .read(budgetListProvider.notifier)
        .updateBudget(item.budget.id, input.amount, input.currencyCode);
  }

  Future<void> _handleDeleteBudget(
    BuildContext context,
    WidgetRef ref,
    BudgetWithSpent item,
    String categoryName,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.budgetDeleteConfirmTitle),
        content: Text(l10n.budgetDeleteConfirmMessage(categoryName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.budgetDialogCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.budgetDialogDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(budgetListProvider.notifier).deleteBudget(item.budget.id);
  }

  Future<_BudgetInput?> _promptBudgetInput(
    BuildContext context, {
    required String title,
    double? initialValue,
    String initialCurrencyCode = 'CNY',
  }) {
    return showDialog<_BudgetInput>(
      context: context,
      builder: (dialogContext) => _BudgetInputDialog(
        title: title,
        initialValue: initialValue,
        initialCurrencyCode: initialCurrencyCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final budgetsAsync = ref.watch(budgetListProvider);
    final forecastAsync = ref.watch(cashFlowForecastProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <Category>[])
        category.id: categoryDisplayName(l10n, category),
    };

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.budgetMonthlySectionTitle,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => _handleAddBudget(context, ref),
              child: Text(
                l10n.budgetAddButtonLabel,
                style: TextStyle(fontSize: 13.sp),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        budgetsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Text(l10n.budgetLoadErrorMessage(e.toString())),
          data: (budgets) {
            if (budgets.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 20.h),
                child: Text(
                  l10n.budgetEmptyStateMessage,
                  style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                  textAlign: TextAlign.center,
                ),
              );
            }
            return Column(
              children: [
                for (final item in budgets)
                  Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: _BudgetCard(
                      item: item,
                      categoryName:
                          categoryNames[item.budget.categoryId] ??
                          item.budget.categoryId,
                      onEdit: () => _handleEditBudget(context, ref, item),
                      onDelete: () => _handleDeleteBudget(
                        context,
                        ref,
                        item,
                        categoryNames[item.budget.categoryId] ??
                            item.budget.categoryId,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.cashFlowForecastSectionTitle,
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => context.push('${AppRoutes.planning}?tab=rules'),
              child: Text(l10n.cashFlowManageRulesButton),
            ),
          ],
        ),
        _ForecastSection(forecastAsync: forecastAsync),
      ],
    );
  }
}

class _ForecastSection extends StatelessWidget {
  const _ForecastSection({required this.forecastAsync});

  final AsyncValue<List<CurrencyForecast>> forecastAsync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return forecastAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Card(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Text(l10n.planningOperationFailed(error.toString())),
        ),
      ),
      data: (forecasts) {
        if (forecasts.isEmpty ||
            forecasts.every((forecast) => forecast.occurrences.isEmpty)) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Text(
                l10n.cashFlowNoUpcomingRulesMessage,
                style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final forecast in forecasts)
              if (forecast.occurrences.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _ForecastCard(forecast: forecast),
                ),
          ],
        );
      },
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.forecast});

  final CurrencyForecast forecast;

  String _money(BuildContext context, double value) {
    return NumberFormat.simpleCurrency(
      name: forecast.currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.cashFlowCurrencyForecastTitle(forecast.currencyCode),
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            Text(
              l10n.cashFlowForecastSummary(
                _money(context, forecast.currentBalance),
                _money(context, forecast.plannedIncome),
                _money(context, forecast.plannedExpense),
                _money(context, forecast.projectedBalance),
              ),
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const Divider(height: 24),
            for (final occurrence in forecast.occurrences)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(occurrence.ruleName),
                subtitle: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatShortDate(occurrence.occursOn),
                ),
                trailing: Text(
                  '${occurrence.type == TransactionType.expense ? '-' : '+'}'
                  '${_money(context, occurrence.amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: occurrence.type == TransactionType.expense
                        ? AppColors.danger
                        : AppColors.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.item,
    required this.categoryName,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetWithSpent item;
  final String categoryName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ratio = item.budget.amountLimit <= 0
        ? 0.0
        : (item.spentAmount / item.budget.amountLimit).clamp(0.0, 1.0);
    final isOverLimit = item.spentAmount > item.budget.amountLimit;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  categoryName,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    if (isOverLimit)
                      Padding(
                        padding: EdgeInsets.only(right: 8.w),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999.r),
                          ),
                          child: Text(
                            l10n.budgetOverLimitLabel,
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 11.sp,
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: onEdit,
                      tooltip: l10n.budgetEditTooltip,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18.sp,
                        color: AppColors.muted,
                      ),
                    ),
                    IconButton(
                      onPressed: onDelete,
                      tooltip: l10n.budgetDeleteTooltip,
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18.sp,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              l10n.budgetSpentOfLimit(
                _formatMoney(
                  context,
                  item.budget.currencyCode,
                  item.spentAmount,
                ),
                _formatMoney(
                  context,
                  item.budget.currencyCode,
                  item.budget.amountLimit,
                ),
              ),
              style: TextStyle(fontSize: 14.sp),
            ),
            SizedBox(height: 8.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8.h,
                backgroundColor: AppColors.line,
                valueColor: AlwaysStoppedAnimation(
                  isOverLimit ? Colors.red : AppColors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMoney(
    BuildContext context,
    String currencyCode,
    double amount,
  ) {
    return NumberFormat.simpleCurrency(
      name: currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(amount);
  }
}

class _BudgetInput {
  const _BudgetInput({required this.amount, required this.currencyCode});

  final double amount;
  final String currencyCode;
}

class _BudgetInputDialog extends StatefulWidget {
  const _BudgetInputDialog({
    required this.title,
    required this.initialCurrencyCode,
    this.initialValue,
  });

  final String title;
  final double? initialValue;
  final String initialCurrencyCode;

  @override
  State<_BudgetInputDialog> createState() => _BudgetInputDialogState();
}

class _BudgetInputDialogState extends State<_BudgetInputDialog> {
  late final _controller = TextEditingController(
    text: widget.initialValue == null
        ? ''
        : widget.initialValue!.toStringAsFixed(2),
  );
  late String _currencyCode = widget.initialCurrencyCode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final amount = double.tryParse(_controller.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.budgetAmountInvalidError)));
      return;
    }
    Navigator.of(
      context,
    ).pop(_BudgetInput(amount: amount, currencyCode: _currencyCode));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(hintText: l10n.budgetAmountFieldHint),
          ),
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
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.budgetDialogCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.budgetDialogSave)),
      ],
    );
  }
}
