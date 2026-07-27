import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/screenshots/screenshot_detection_setting_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider).value ?? ThemeMode.system;
    final screenshotDetectionEnabled =
        ref.watch(screenshotDetectionSettingControllerProvider).value ?? true;
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).value;
    final sessionLabel = session?.label ?? '未登录';
    final sessionSubtitle = session == null
        ? '未登录'
        : session.isDemo
            ? '$sessionLabel · 演示账号(本地模拟)'
            : session.isAnonymous
                ? '离线模式，未跨设备同步'
                : '$sessionLabel · 已登录';
    final avatarLetter = sessionLabel.isNotEmpty ? sessionLabel[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration:
                BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(20.r)),
            child: Row(
              children: [
                Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(15.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(avatarLetter,
                      style: TextStyle(
                          color: AppColors.accent, fontSize: 21.sp, fontWeight: FontWeight.w800)),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('我的记账本',
                          style: TextStyle(
                              color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w700)),
                      Text(sessionSubtitle,
                          style: TextStyle(color: Colors.white70, fontSize: 13.sp),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _SectionLabel('外观'),
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('跟随系统')),
                  ButtonSegment(value: ThemeMode.light, label: Text('浅色')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('深色')),
                ],
                selected: {themeMode},
                onSelectionChanged: (selection) {
                  ref
                      .read(themeModeControllerProvider.notifier)
                      .setThemeMode(selection.first);
                },
              ),
            ),
          ),
          const _SectionLabel('记账与分类'),
          _SettingsCard(rows: [
            _SettingsRowData(
              icon: Icons.grid_view_rounded,
              title: '分类管理',
              subtitle: '一级 8 个 · 二级 32 个',
              onTap: () => context.push(AppRoutes.categoryManagement),
            ),
            const _SettingsRowData(
                icon: Icons.dashboard_customize_outlined, title: '记账模板', subtitle: '快速填写常用支出'),
            _SettingsRowData(
              icon: Icons.account_balance_wallet_outlined,
              title: '账户管理',
              subtitle: '现金、信用卡、电子钱包',
              onTap: () => context.push(AppRoutes.accountManagement),
            ),
          ]),
          const _SectionLabel('数据与隐私'),
          _SettingsCard(rows: [
            _SettingsRowData(
              icon: Icons.download_outlined,
              title: '导出 CSV / Excel',
              subtitle: '交易、余额变更和修改记录',
              onTap: () => context.push(AppRoutes.excelExport),
            ),
            const _SettingsRowData(icon: Icons.image_outlined, title: 'OCR 原图保存', subtitle: '识别完成后保留 30 天'),
            const _SettingsRowData(icon: Icons.delete_outline, title: '删除 OCR 原图', subtitle: '清理已识别的原始图片'),
          ]),
          SizedBox(height: 8.h),
          // 涉及主动读取相册，_SettingsCard 的通用行只支持文本/箭头 trailing，
          // 放不下 Switch，比照上面"外观"分区已经跳出 _SettingsCard 的做法
          // 单独放一张 Card。
          Card(
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              secondary: CircleAvatar(
                backgroundColor: AppColors.accentSoft,
                foregroundColor: AppColors.accent,
                child: Icon(Icons.screenshot_outlined, size: 18.sp),
              ),
              title: Text(l10n.screenshotDetectionSettingTitle,
                  style: TextStyle(fontSize: 14.sp, color: AppColors.ink)),
              subtitle: Text(l10n.screenshotDetectionSettingSubtitle,
                  style: TextStyle(fontSize: 12.sp)),
              value: screenshotDetectionEnabled,
              onChanged: (value) => ref
                  .read(screenshotDetectionSettingControllerProvider.notifier)
                  .setEnabled(value),
            ),
          ),
          const _SectionLabel('使用方式'),
          const _SettingsCard(rows: [
            _SettingsRowData(icon: Icons.edit_outlined, title: '手动离线记账', subtitle: '无网络也可以继续记录', trailing: '已启用'),
            _SettingsRowData(icon: Icons.center_focus_weak_outlined, title: '图片 OCR', subtitle: '拍照后直接编辑并保存', trailing: '可用'),
            _SettingsRowData(icon: Icons.sync_disabled_outlined, title: '银行账户同步', subtitle: '本产品不提供此功能', trailing: '不提供'),
          ]),
          const _SectionLabel('关于'),
          _SettingsCard(rows: [
            const _SettingsRowData(
                icon: Icons.favorite_border, title: '隐私与数据', subtitle: '数据导出、删除和图片保留设置'),
            _SettingsRowData(
              icon: Icons.logout,
              title: '退出当前账号',
              subtitle: '本地数据不会被自动删除',
              danger: true,
              onTap: () async {
                await ref.read(authControllerProvider.notifier).signOut();
                if (context.mounted) context.go(AppRoutes.login);
              },
            ),
          ]),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 18.h, 4.w, 8.h),
      child: Text(text,
          style: TextStyle(fontSize: 12.sp, color: AppColors.muted, fontWeight: FontWeight.w700)),
    );
  }
}

class _SettingsRowData {
  const _SettingsRowData({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.danger = false,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final bool danger;
  final VoidCallback? onTap;
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.rows});
  final List<_SettingsRowData> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final row in rows)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.accentSoft,
                foregroundColor: AppColors.accent,
                child: Icon(row.icon, size: 18.sp),
              ),
              title: Text(row.title,
                  style: TextStyle(
                      fontSize: 14.sp, color: row.danger ? AppColors.danger : AppColors.ink)),
              subtitle: Text(row.subtitle, style: TextStyle(fontSize: 12.sp)),
              trailing: row.trailing != null
                  ? Text(row.trailing!, style: TextStyle(color: AppColors.muted, fontSize: 12.sp))
                  : Icon(Icons.chevron_right, color: AppColors.muted, size: 20.sp),
              onTap: row.onTap ?? () {}, // 未接入的行先保持无操作，TODO 见 CLAUDE.md/AGENTS.md
            ),
        ],
      ),
    );
  }
}
