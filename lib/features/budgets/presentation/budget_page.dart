import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/domain/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/budget_providers.dart';
import 'budget_category_picker.dart';

/// 预算页：本月预算列表(支持新增/编辑/删除，一级分类选择) + 年度/不规则
/// 支出、未来 30 天提醒(继续保持静态占位，不在本次数据接入范围)。
class BudgetPage extends ConsumerWidget {
  const BudgetPage({super.key});

  Future<void> _handleAddBudget(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final category = await showBudgetCategoryPicker(context);
    if (category == null) return;
    if (!context.mounted) return;

    final amount = await _promptAmount(context, title: l10n.budgetAddDialogTitle);
    if (amount == null) return;

    await ref.read(budgetListProvider.notifier).createBudget(
          categoryId: category.id,
          amountLimit: amount,
        );
  }

  Future<void> _handleEditBudget(BuildContext context, WidgetRef ref, BudgetWithSpent item) async {
    final l10n = AppLocalizations.of(context)!;
    final amount = await _promptAmount(
      context,
      title: l10n.budgetEditDialogTitle,
      initialValue: item.budget.amountLimit,
    );
    if (amount == null) return;
    await ref.read(budgetListProvider.notifier).updateBudget(item.budget.id, amount);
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

  Future<double?> _promptAmount(
    BuildContext context, {
    required String title,
    double? initialValue,
  }) {
    return showDialog<double>(
      context: context,
      builder: (dialogContext) => _AmountInputDialog(title: title, initialValue: initialValue),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final budgetsAsync = ref.watch(budgetListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <Category>[])
        category.id: category.name,
    };

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('本月预算', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
            TextButton(
              onPressed: () => _handleAddBudget(context, ref),
              child: Text(l10n.budgetAddButtonLabel, style: TextStyle(fontSize: 13.sp)),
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
                      categoryName: categoryNames[item.budget.categoryId] ?? item.budget.categoryId,
                      onEdit: () => _handleEditBudget(context, ref, item),
                      onDelete: () => _handleDeleteBudget(
                        context,
                        ref,
                        item,
                        categoryNames[item.budget.categoryId] ?? item.budget.categoryId,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: 10.h),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('年度/不规则支出', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      child: Text('已识别 4 项',
                          style: TextStyle(color: AppColors.accent, fontSize: 12.sp)),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                const _ReminderRow(label: '保险 · 7月15日', value: '¥ 1,200'),
                const _ReminderRow(label: '旅行 · 8月', value: '¥ 3,000'),
              ],
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('未来 30 天提醒', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                SizedBox(height: 6.h),
                Text('如果保持当前支出，月底仍有 ¥2,140 可用。',
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp)),
              ],
            ),
          ),
        ),
      ],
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
                Text(categoryName, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                Row(
                  children: [
                    if (isOverLimit)
                      Padding(
                        padding: EdgeInsets.only(right: 8.w),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999.r),
                          ),
                          child: Text(l10n.budgetOverLimitLabel,
                              style: TextStyle(color: Colors.red, fontSize: 11.sp)),
                        ),
                      ),
                    InkWell(onTap: onEdit, child: Icon(Icons.edit_outlined, size: 18.sp, color: AppColors.muted)),
                    SizedBox(width: 10.w),
                    InkWell(onTap: onDelete, child: Icon(Icons.delete_outline, size: 18.sp, color: AppColors.muted)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              l10n.budgetSpentOfLimit(
                item.spentAmount.toStringAsFixed(2),
                item.budget.amountLimit.toStringAsFixed(2),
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
                valueColor: AlwaysStoppedAnimation(isOverLimit ? Colors.red : AppColors.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountInputDialog extends StatefulWidget {
  const _AmountInputDialog({required this.title, this.initialValue});

  final String title;
  final double? initialValue;

  @override
  State<_AmountInputDialog> createState() => _AmountInputDialogState();
}

class _AmountInputDialogState extends State<_AmountInputDialog> {
  late final _controller = TextEditingController(
    text: widget.initialValue == null ? '' : widget.initialValue!.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final amount = double.tryParse(_controller.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.budgetAmountInvalidError)));
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(hintText: l10n.budgetAmountFieldHint),
        onSubmitted: (_) => _submit(),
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

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14.sp)),
          Text(value, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
