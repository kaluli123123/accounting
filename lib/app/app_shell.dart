import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';
import '../core/screenshots/screenshot_detection_setting_controller.dart';
import '../core/screenshots/screenshot_suggestion_banner.dart';
import '../core/screenshots/screenshot_suggestion_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/transactions/presentation/entry_sheet.dart';
import '../l10n/app_localizations.dart';

/// 底部导航 + 中间悬浮"记一笔"按钮的外壳，对应低保真原型的
/// 首页 / 报表 / [FAB] / 预算 / 共享 五宫格布局。
///
/// 同时是"最新截图"全局悬浮提示的挂载点：这里是 ShellRoute 的路由内容，
/// `context` 天然带 go_router 内部的 Navigator，能直接 `showEntrySheet`；
/// 挂在 `MaterialApp.router` 的 builder 层则拿不到内部 Navigator。设置页/
/// 登录页不在 ShellRoute 子树里，因此悬浮提示不覆盖这两个页面。
class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const _tabs = [
    (AppRoutes.home, Icons.home_outlined, Icons.home),
    (AppRoutes.reports, Icons.bar_chart_outlined, Icons.bar_chart),
    (AppRoutes.budget, Icons.pie_chart_outline, Icons.pie_chart),
    (AppRoutes.family, Icons.groups_outlined, Icons.groups),
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _tabs.indexWhere((tab) => tab.$1 == location);
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = _currentIndex(context);
    final l10n = AppLocalizations.of(context)!;
    final labels = [
      l10n.navigationHome,
      l10n.navigationReports,
      l10n.navigationBudget,
      l10n.navigationShared,
    ];
    final title = labels[currentIndex];
    final suggestion = ref.watch(screenshotSuggestionControllerProvider);
    final detectionEnabled =
        ref.watch(screenshotDetectionSettingControllerProvider).value ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        centerTitle: false,
        actions: [
          TextButton(
            onPressed: () => context.push(AppRoutes.settings),
            child: Text(l10n.navigationSettings),
          ),
        ],
      ),
      body: Stack(
        children: [
          child,
          if (suggestion != null && detectionEnabled)
            Positioned(
              top: 0,
              left: 12.w,
              right: 12.w,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: ScreenshotSuggestionBanner(
                    suggestion: suggestion,
                    onUse: () {
                      showEntrySheet(context, initialAttachment: suggestion);
                      ref
                          .read(screenshotSuggestionControllerProvider.notifier)
                          .useSuggestion();
                    },
                    onDismiss: () => ref
                        .read(screenshotSuggestionControllerProvider.notifier)
                        .dismissSuggestion(),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showEntrySheet(context),
        tooltip: l10n.entrySheetTitle,
        shape: const CircleBorder(),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.w,
        height: 64.h,
        padding: EdgeInsets.zero,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(context, _tabs[0], labels[0], currentIndex == 0),
            _navItem(context, _tabs[1], labels[1], currentIndex == 1),
            SizedBox(width: 48.w), // 让位给中间的 FAB
            _navItem(context, _tabs[2], labels[2], currentIndex == 2),
            _navItem(context, _tabs[3], labels[3], currentIndex == 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    (String, IconData, IconData) tab,
    String label,
    bool selected,
  ) {
    final (path, outlineIcon, filledIcon) = tab;
    final color = selected ? AppColors.accent : AppColors.muted;
    return InkWell(
      onTap: () => context.go(path),
      customBorder: const CircleBorder(),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? filledIcon : outlineIcon,
              color: color,
              size: 22.sp,
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.sp,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
