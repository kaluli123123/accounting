import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../l10n/app_localizations.dart';

/// 预算的分类选择弹窗：只列一级分类(不下钻二级)，比
/// `transactions/presentation/category_picker_sheet.dart` 简单。弹窗内容
/// 直接 `ref.watch(categoryListProvider)`，不在打开前用 `ref.read` 预取，
/// 避免 provider 首次订阅的时序问题(entry_sheet.dart Task 9 踩过的坑)。
Future<Category?> showBudgetCategoryPicker(BuildContext context) {
  return showModalBottomSheet<Category>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) => const _BudgetCategoryPickerContent(),
  );
}

class _BudgetCategoryPickerContent extends ConsumerWidget {
  const _BudgetCategoryPickerContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(categoryListProvider);
    return SafeArea(
      child: categoriesAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, st) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.categoryLoadErrorMessage(e.toString())),
        ),
        data: (categories) => categories.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.categoryEmptyStateMessage),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final category in categories)
                    ListTile(
                      title: Text(categoryDisplayName(l10n, category)),
                      onTap: () => Navigator.of(context).pop(category),
                    ),
                ],
              ),
      ),
    );
  }
}
