import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 配色来源：docs/architecture.md 对齐的低保真原型
/// (19-记账软件手机端低保真原型.html 中的 CSS 自定义属性)
abstract final class AppColors {
  static const ink = Color(0xFF19251F);
  static const muted = Color(0xFF718078);
  static const line = Color(0xFFE3E9E4);
  static const paper = Color(0xFFF7FAF7);
  static const card = Color(0xFFFFFFFF);
  static const accent = Color(0xFF2E7D59);
  static const accentSoft = Color(0xFFE3F1E9);
  static const warn = Color(0xFF9B621E);
  static const danger = Color(0xFFA44B43);
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
      primary: AppColors.accent,
      surface: AppColors.paper,
      error: AppColors.danger,
    );
    return _base(scheme).copyWith(
      scaffoldBackgroundColor: AppColors.paper,
      cardColor: AppColors.card,
      dividerColor: AppColors.line,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
      error: AppColors.danger,
    );
    return _base(scheme);
  }

  static ThemeData _base(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
          side: BorderSide(color: AppColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: AppColors.accentSoft,
      ),
      // AppShell 的 FAB 用 centerDocked：默认 fixed 的 SnackBar 高度会被计入
      // FAB 位置计算，弹 toast 时会把 FAB 顶起来再落回去。改成 floating 让
      // SnackBar 以浮层形式出现，不参与 FAB 布局。
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
