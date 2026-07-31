import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/router/app_router.dart';
import '../core/security/app_security_layer.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_controller.dart';
import '../features/sync/application/sync_controller.dart';
import '../l10n/app_localizations.dart';

/// 设计基准取 375x812pt(iPhone X/XS/11 Pro/12/13 mini 的逻辑分辨率，
/// 也是 Figma 经典 iPhone X 画板默认尺寸，flutter_screenutil 业内最常用的基准)。
/// 全部界面尺寸/字号通过 .w/.h/.sp/.r 扩展相对这个基准换算，在其他机型上等比适配。
const kDesignSize = Size(375, 812);

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncControllerProvider);
    final router = ref.watch(appRouterProvider);
    final themeMode =
        ref.watch(themeModeControllerProvider).value ?? ThemeMode.system;

    return ScreenUtilInit(
      designSize: kDesignSize,
      minTextAdapt: true,
      // 默认字号解析器按屏幕宽度放大，会让桌面 Web 的窄弹窗出现超大文字；
      // 显式走 scaleText，取宽高较小比例，同时保留移动端原有适配。
      fontSizeResolver: (fontSize, screenUtil) =>
          fontSize.toDouble() * screenUtil.scaleText,
      builder: (context, child) {
        return MaterialApp.router(
          onGenerateTitle: (context) =>
              AppLocalizations.of(context)?.appTitle ?? '',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              AppSecurityLayer(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
