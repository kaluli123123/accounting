import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'app_lock_controller.dart';
import 'rasp_controller.dart';

/// 包在路由内容外层的安全界面：先遮蔽锁定内容，再显示需要用户知晓的
/// 高风险运行环境告警。它不负责导航，也不修改任何业务数据。
class AppSecurityLayer extends ConsumerWidget {
  const AppSecurityLayer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockState = ref.watch(appLockControllerProvider);
    final raspState = ref.watch(raspControllerProvider).value;
    final threats =
        raspState?.unacknowledgedActionableThreats ?? const <SecurityThreat>{};

    final protectedContent = Stack(
      children: [
        child,
        if (threats.isNotEmpty)
          Positioned(
            top: 0,
            left: 12.w,
            right: 12.w,
            child: SafeArea(
              bottom: false,
              child: _SecurityWarningCard(
                threatCount: threats.length,
                onDismiss: () => ref
                    .read(raspControllerProvider.notifier)
                    .acknowledgeActionableThreats(),
              ),
            ),
          ),
      ],
    );

    return lockState.when(
      loading: () => const ColoredBox(
        color: AppColors.paper,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => _AppLockLoadFailure(
        onRetry: () => ref.invalidate(appLockControllerProvider),
      ),
      data: (value) => value.isEnabled && value.isLocked
          ? _LockedScreen(isAuthenticating: value.isAuthenticating)
          : protectedContent,
    );
  }
}

class _LockedScreen extends ConsumerWidget {
  const _LockedScreen({required this.isAuthenticating});

  final bool isAuthenticating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(28.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 52.sp),
                SizedBox(height: 20.h),
                Text(
                  l10n.appLockScreenTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8.h),
                Text(l10n.appLockScreenMessage, textAlign: TextAlign.center),
                SizedBox(height: 24.h),
                FilledButton.icon(
                  onPressed: isAuthenticating
                      ? null
                      : () async {
                          final result = await ref
                              .read(appLockControllerProvider.notifier)
                              .unlock(l10n.appLockReason);
                          if (context.mounted &&
                              result == AppLockResult.failed) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.appLockAuthenticationFailed),
                              ),
                            );
                          }
                        },
                  icon: isAuthenticating
                      ? SizedBox.square(
                          dimension: 18.sp,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.fingerprint),
                  label: Text(l10n.appLockUnlockButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLockLoadFailure extends StatelessWidget {
  const _AppLockLoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.appLockLoadFailed, textAlign: TextAlign.center),
              SizedBox(height: 16.h),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(l10n.appLockRetryButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecurityWarningCard extends StatelessWidget {
  const _SecurityWarningCard({
    required this.threatCount,
    required this.onDismiss,
  });

  final int threatCount;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: AppColors.danger,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14.w, 10.h, 6.w, 10.h),
        child: Row(
          children: [
            const Icon(Icons.gpp_bad_outlined, color: Colors.white),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                l10n.raspWarningMessage(threatCount),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              tooltip: l10n.raspWarningDismiss,
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
