import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// "选择分类"底部弹窗：左侧一级分类，右侧对应二级分类，
/// 对齐原型的 category-picker 布局。返回结构化的 [CategoryPickResult]，
/// 同时带 "一级 / 二级" 展示文案和真正持久化要用的 `categoryId`。
Future<CategoryPickResult?> showCategoryPicker(BuildContext context) {
  return showModalBottomSheet<CategoryPickResult>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) => const _CategoryPickerContent(),
  );
}

/// 分类选择结果：`categoryId` 供持久化和预算匹配使用(只认一级分类)，
/// `displayLabel` 是 "一级 / 二级" 格式的展示文案，和之前返回的纯字符串
/// 格式保持一致，UI 层不需要改展示逻辑。
class CategoryPickResult {
  const CategoryPickResult({
    required this.categoryId,
    required this.categoryName,
    required this.subcategoryName,
  });

  final String categoryId;
  final String categoryName;
  final String subcategoryName;

  String get displayLabel => subcategoryName.isEmpty
      ? categoryName
      : '$categoryName / $subcategoryName';
}

class _CategoryPickerContent extends ConsumerStatefulWidget {
  const _CategoryPickerContent();

  @override
  ConsumerState<_CategoryPickerContent> createState() =>
      _CategoryPickerContentState();
}

class _CategoryPickerContentState
    extends ConsumerState<_CategoryPickerContent> {
  late Category _active;
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categoriesAsync = ref.watch(categoryListProvider);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Padding(
        padding: EdgeInsets.all(18.w),
        child: categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) =>
              Center(child: Text(l10n.categoryLoadErrorMessage(e.toString()))),
          data: (categories) {
            if (categories.isEmpty) {
              return Center(child: Text(l10n.categoryEmptyStateMessage));
            }
            if (!_initialized) {
              _active = categories.first;
              _initialized = true;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.categoryPickerTitle,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 12.h),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 100.w,
                        child: ListView(
                          children: [
                            for (final category in categories)
                              _MainCategoryTile(
                                category: category,
                                selected: category.id == _active.id,
                                onTap: () => setState(() => _active = category),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: 12.w),
                          // 用 Wrap 而不是 GridView：GridView 等分列宽会把长一点的
                          // 分类名挤到换行、看起来像竖排；Wrap 按文字内容自适应宽度。
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 8.w,
                              runSpacing: 8.h,
                              children: [
                                for (final sub in _active.subcategories)
                                  OutlinedButton(
                                    onPressed: () => Navigator.of(context).pop(
                                      CategoryPickResult(
                                        categoryId: _active.id,
                                        categoryName: categoryDisplayName(
                                          l10n,
                                          _active,
                                        ),
                                        subcategoryName: subcategoryDisplayName(
                                          l10n,
                                          sub,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      subcategoryDisplayName(l10n, sub),
                                      style: TextStyle(fontSize: 12.sp),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MainCategoryTile extends StatelessWidget {
  const _MainCategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 13.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          border: selected
              ? Border(
                  left: BorderSide(color: AppColors.accent, width: 3.w),
                )
              : null,
        ),
        child: Text(
          categoryDisplayName(l10n, category),
          style: TextStyle(
            fontSize: 13.sp,
            color: selected ? AppColors.ink : AppColors.muted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
