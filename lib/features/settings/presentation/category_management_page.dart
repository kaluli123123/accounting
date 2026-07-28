import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/domain/category.dart';
import '../../../core/categories/domain/category_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';

/// 分类管理页：一级/二级分类的 master-detail 视图，对齐原型 openSheet('categories')。
/// 一级/二级分类的增删和拖拽排序已接入本地 Drift 仓库并持久化。
/// 顶部"编辑"/"完成"按钮切换编辑态：非编辑态只读展示，编辑态下一级分类
/// 侧边栏和二级分类 chip 都会抖动，并显示删除小红点/x，可拖拽调整顺序。
class CategoryManagementPage extends ConsumerStatefulWidget {
  const CategoryManagementPage({super.key});

  @override
  ConsumerState<CategoryManagementPage> createState() =>
      _CategoryManagementPageState();
}

class _CategoryManagementPageState
    extends ConsumerState<CategoryManagementPage> {
  String? _activeId;
  bool _editMode = false;

  void _notice(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleEditMode() => setState(() => _editMode = !_editMode);

  Future<void> _handleReorderCategories(
    List<Category> categories,
    int oldIndex,
    int newIndex,
  ) async {
    final ids = categories.map((c) => c.id).toList();
    final movedId = ids.removeAt(oldIndex);
    ids.insert(newIndex, movedId);
    await ref.read(categoryListProvider.notifier).reorderCategories(ids);
  }

  Future<void> _handleReorderSubcategory(
    Category active,
    int fromIndex,
    int toIndex,
  ) async {
    if (fromIndex == toIndex) return;
    final ids = active.subcategories.map((s) => s.id).toList();
    final movedId = ids.removeAt(fromIndex);
    ids.insert(toIndex, movedId);
    await ref
        .read(categoryListProvider.notifier)
        .reorderSubcategories(active.id, ids);
  }

  /// 弹出一个输入分类名称的对话框，取消返回 null，确认返回去除首尾空白后的非空名称。
  Future<String?> _promptForName(
    String title, {
    String? initialValue,
    String? confirmLabel,
  }) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => _NameInputDialog(
        title: title,
        hint: l10n.categoryNameFieldHint,
        cancelLabel: l10n.categoryDialogCancel,
        confirmLabel: confirmLabel ?? l10n.categoryDialogAdd,
        requiredError: l10n.categoryNameRequiredError,
        initialValue: initialValue,
      ),
    );
  }

  /// 弹出删除确认对话框，返回用户是否确认删除。
  Future<bool> _confirmDelete({
    required String title,
    required String message,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.categoryDialogCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.categoryDialogDelete),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _handleAddCategory() async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptForName(l10n.categoryAddLevel1Title);
    if (name == null) return;
    await ref.read(categoryListProvider.notifier).addCategory(name);
    if (!mounted) return;
    _notice(l10n.categoryAddedLevel1Snackbar(name));
  }

  Future<void> _handleDeleteCategory(Category category) async {
    final l10n = AppLocalizations.of(context)!;
    final displayName = categoryDisplayName(l10n, category);
    final confirmed = await _confirmDelete(
      title: l10n.categoryDeleteLevel1Title,
      message: l10n.categoryDeleteLevel1Message(displayName),
    );
    if (!confirmed) return;
    try {
      await ref.read(categoryListProvider.notifier).deleteCategory(category.id);
    } on CategoryInUseException {
      if (!mounted) return;
      _notice(l10n.categoryDeleteInUseMessage);
      return;
    }
    if (!mounted) return;
    _notice(l10n.categoryDeletedLevel1Snackbar(displayName));
  }

  Future<void> _handleRenameCategory(Category category) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptForName(
      l10n.categoryRenameLevel1Title,
      initialValue: categoryDisplayName(l10n, category),
      confirmLabel: l10n.categoryDialogSave,
    );
    if (name == null || name == category.name) return;
    await ref
        .read(categoryListProvider.notifier)
        .renameCategory(category.id, name);
    if (!mounted) return;
    _notice(l10n.categoryRenamedLevel1Snackbar(name));
  }

  Future<void> _handleAddSubcategory(Category active) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptForName(l10n.categoryAddLevel2Title);
    if (name == null) return;
    await ref
        .read(categoryListProvider.notifier)
        .addSubcategory(active.id, name);
    if (!mounted) return;
    _notice(l10n.categoryAddedLevel2Snackbar(name));
  }

  Future<void> _handleDeleteSubcategory(
    Category active,
    Subcategory sub,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final displayName = subcategoryDisplayName(l10n, sub);
    final confirmed = await _confirmDelete(
      title: l10n.categoryDeleteLevel2Title,
      message: l10n.categoryDeleteLevel2Message(displayName),
    );
    if (!confirmed) return;
    await ref
        .read(categoryListProvider.notifier)
        .deleteSubcategory(active.id, sub.id);
    if (!mounted) return;
    _notice(l10n.categoryDeletedLevel2Snackbar(displayName));
  }

  Future<void> _handleRenameSubcategory(
    Category active,
    Subcategory subcategory,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptForName(
      l10n.categoryRenameLevel2Title,
      initialValue: subcategoryDisplayName(l10n, subcategory),
      confirmLabel: l10n.categoryDialogSave,
    );
    if (name == null || name == subcategory.name) return;
    await ref
        .read(categoryListProvider.notifier)
        .renameSubcategory(active.id, subcategory.id, name);
    if (!mounted) return;
    _notice(l10n.categoryRenamedLevel2Snackbar(name));
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryListProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoryManagementPageTitle)),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) =>
            Center(child: Text(l10n.categoryLoadErrorMessage(e.toString()))),
        data: (categories) => _buildBody(categories),
      ),
    );
  }

  Widget _buildBody(List<Category> categories) {
    final l10n = AppLocalizations.of(context)!;
    final hasCategories = categories.isNotEmpty;
    final active = hasCategories
        ? categories.firstWhere(
            (c) => c.id == _activeId,
            orElse: () => categories.first,
          )
        : null;

    return Padding(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.categoryManagementDescription,
            style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
          ),
          SizedBox(height: 14.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.categoryMyCategoriesTitle,
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: _handleAddCategory,
                    child: Text(
                      l10n.categoryAddLevel1Button,
                      style: TextStyle(fontSize: 13.sp),
                    ),
                  ),
                  TextButton(
                    onPressed: hasCategories ? _toggleEditMode : null,
                    child: Text(
                      _editMode
                          ? l10n.categoryEditModeExit
                          : l10n.categoryEditModeEnter,
                      style: TextStyle(fontSize: 13.sp),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Expanded(
            child: !hasCategories || active == null
                ? Center(
                    child: Text(
                      l10n.categoryEmptyStateMessage,
                      style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                      textAlign: TextAlign.center,
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 100.w,
                          child: ColoredBox(
                            color: const Color(0xFFF3F7F4),
                            child: _editMode
                                ? ReorderableListView.builder(
                                    itemCount: categories.length,
                                    onReorderItem: (oldIndex, newIndex) =>
                                        _handleReorderCategories(
                                          categories,
                                          oldIndex,
                                          newIndex,
                                        ),
                                    itemBuilder: (context, index) {
                                      final category = categories[index];
                                      return _JiggleWrapper(
                                        key: ValueKey(category.id),
                                        seed: index,
                                        child: Stack(
                                          children: [
                                            _MainCategoryTile(
                                              category: category,
                                              selected:
                                                  category.id == active.id,
                                              onTap: () => setState(
                                                () => _activeId = category.id,
                                              ),
                                            ),
                                            Positioned(
                                              right: 2.w,
                                              top: 2.h,
                                              child: _DeleteBadge(
                                                tooltip:
                                                    l10n.categoryDialogDelete,
                                                onTap: () =>
                                                    _handleDeleteCategory(
                                                      category,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  )
                                : ListView(
                                    children: [
                                      for (final category in categories)
                                        _MainCategoryTile(
                                          category: category,
                                          selected: category.id == active.id,
                                          onTap: () => setState(
                                            () => _activeId = category.id,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(14.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        categoryDisplayName(l10n, active),
                                        style: TextStyle(
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (_editMode)
                                      IconButton(
                                        tooltip: l10n.categoryRenameAction,
                                        onPressed: () =>
                                            _handleRenameCategory(active),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                  ],
                                ),
                                SizedBox(height: 10.h),
                                // 用 Wrap 而不是 GridView：GridView 等分列宽会把"早餐晚餐"这种
                                // 4 字名称挤到换行、看起来像竖排；Wrap 按文字内容自适应宽度，
                                // 一行放不下就整体换到下一行，单个名称内部始终横排不拆字。
                                Expanded(
                                  child: SingleChildScrollView(
                                    child: Wrap(
                                      spacing: 8.w,
                                      runSpacing: 8.h,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < active.subcategories.length;
                                          i++
                                        )
                                          _buildSubcategoryChip(
                                            active,
                                            active.subcategories[i],
                                            i,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.tonal(
                                    onPressed: () =>
                                        _handleAddSubcategory(active),
                                    child: Text(
                                      l10n.categoryAddLevel2Button,
                                      style: TextStyle(fontSize: 13.sp),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          SizedBox(height: 12.h),
          Card(
            child: Padding(
              padding: EdgeInsets.all(14.w),
              child: Text(
                l10n.categorySharingDescription,
                style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 非编辑态是普通只读 Chip；编辑态套上抖动动画 + Draggable/DragTarget，
  /// 拖拽换位时通过 index 直接和目标位置的 index 交换顺序。
  Widget _buildSubcategoryChip(Category active, Subcategory sub, int index) {
    final l10n = AppLocalizations.of(context)!;
    final baseChip = Chip(
      label: Text(
        subcategoryDisplayName(l10n, sub),
        style: TextStyle(fontSize: 12.sp),
      ),
      deleteIcon: Icon(Icons.cancel, size: 16.sp),
      onDeleted: _editMode ? () => _handleDeleteSubcategory(active, sub) : null,
    );
    final chip = _editMode
        ? Tooltip(
            message: l10n.categoryRenameAction,
            child: GestureDetector(
              onTap: () => _handleRenameSubcategory(active, sub),
              child: baseChip,
            ),
          )
        : baseChip;
    if (!_editMode) {
      return KeyedSubtree(key: ValueKey(sub.id), child: chip);
    }
    return _JiggleWrapper(
      key: ValueKey(sub.id),
      seed: index,
      child: DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != index,
        onAcceptWithDetails: (details) =>
            _handleReorderSubcategory(active, details.data, index),
        builder: (context, candidateData, rejectedData) => Draggable<int>(
          data: index,
          feedback: Material(color: Colors.transparent, child: chip),
          childWhenDragging: Opacity(opacity: 0.3, child: chip),
          child: chip,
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

/// 编辑态下包裹分类/子分类条目的抖动动画：小幅左右摆动，模拟 iOS 长按进入
/// 编辑态后图标的抖动效果，提示"当前可拖拽排序"。用 seed 错开相邻条目的
/// 摆动方向，避免所有条目同步摆动显得呆板。
class _JiggleWrapper extends StatefulWidget {
  const _JiggleWrapper({super.key, required this.seed, required this.child});

  final int seed;
  final Widget child;

  @override
  State<_JiggleWrapper> createState() => _JiggleWrapperState();
}

class _JiggleWrapperState extends State<_JiggleWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = widget.seed.isEven ? 1.0 : -1.0;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final angle = (_controller.value - 0.5) * 0.05 * direction;
        return Transform.rotate(angle: angle, child: child);
      },
    );
  }
}

/// 编辑态下叠加在条目右上角的删除小红点，点击后走和普通删除按钮一样的
/// 二次确认流程(见 _handleDeleteCategory/_handleDeleteSubcategory)。
class _DeleteBadge extends StatelessWidget {
  const _DeleteBadge({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Icon(Icons.remove_circle, color: Colors.red, size: 18.sp),
      ),
    );
  }
}

/// 新增分类名称的输入对话框：自带 TextEditingController 生命周期管理，
/// 避免在外层用 async 函数持有 controller 时，对话框关闭动画期间提前 dispose
/// 导致的 "used after disposed" 崩溃。
class _NameInputDialog extends StatefulWidget {
  const _NameInputDialog({
    required this.title,
    required this.hint,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.requiredError,
    this.initialValue,
  });

  final String title;
  final String hint;
  final String cancelLabel;
  final String confirmLabel;
  final String requiredError;
  final String? initialValue;

  @override
  State<_NameInputDialog> createState() => _NameInputDialogState();
}

class _NameInputDialogState extends State<_NameInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(widget.requiredError)));
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
