import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'screenshot_suggestion.dart';

/// 全局悬浮提示卡片：展示检测到的截图缩略图 + "使用" 按钮 + 关闭图标，
/// 挂载在 [AppShell] 上（见 app_shell.dart），覆盖首页/报表/预算/共享
/// 四个主 Tab。`thumbnail` 取不到时不渲染，避免出现空图标占位。
class ScreenshotSuggestionBanner extends StatelessWidget {
  const ScreenshotSuggestionBanner({
    required this.suggestion,
    required this.onUse,
    required this.onDismiss,
    super.key,
  });

  final ScreenshotSuggestion suggestion;
  final VoidCallback onUse;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final thumbnail = suggestion.thumbnail;
    if (thumbnail == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16.r),
      elevation: 4,
      child: Container(
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: Image.memory(
                thumbnail,
                width: 44.w,
                height: 44.w,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                l10n.screenshotSuggestionMessage,
                style: TextStyle(fontSize: 13.sp, color: AppColors.ink),
              ),
            ),
            SizedBox(width: 8.w),
            TextButton(
              onPressed: onUse,
              child: Text(
                l10n.screenshotSuggestionUseAction,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
            InkWell(
              onTap: onDismiss,
              child: Icon(Icons.close, size: 18.sp, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
