import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/categories/category_providers.dart';
import '../../../core/firebase/firebase_runtime.dart';
import '../../../core/router/app_router.dart';
import '../../../core/screenshots/screenshot_detection_setting_controller.dart';
import '../../../core/security/app_lock_controller.dart';
import '../../../core/security/rasp_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_repository.dart';
import '../../sync/application/sync_controller.dart';
import '../../sync/domain/sync_models.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode =
        ref.watch(themeModeControllerProvider).value ?? ThemeMode.system;
    final screenshotDetectionEnabled =
        ref.watch(screenshotDetectionSettingControllerProvider).value ?? true;
    final appLockState = ref.watch(appLockControllerProvider).value;
    final raspState = ref.watch(raspControllerProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).value;
    final syncSummary = ref.watch(syncControllerProvider).value;
    final categories = ref.watch(categoryListProvider).value ?? const [];
    final subcategoryCount = categories.fold<int>(
      0,
      (total, category) => total + category.subcategories.length,
    );
    final sessionLabel = session == null
        ? l10n.settingsSignedOutLabel
        : session.label.isNotEmpty
        ? session.label
        : session.isAnonymous
        ? l10n.authAnonymousUserLabel
        : l10n.authUnknownUserLabel;
    final sessionSubtitle = session == null
        ? l10n.settingsSignedOutLabel
        : session.isDemo
        ? l10n.settingsDemoSessionLabel(sessionLabel)
        : session.isAnonymous
        ? l10n.settingsOfflineSessionLabel
        : l10n.settingsSignedInSessionLabel(sessionLabel);
    final avatarLetter = sessionLabel.isNotEmpty
        ? sessionLabel[0].toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationSettings)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(20.r),
            ),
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
                  child: Text(
                    avatarLetter,
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 21.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.settingsLedgerTitle,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        sessionSubtitle,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13.sp,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _SectionLabel(l10n.settingsAppearanceSection),
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(l10n.settingsThemeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(l10n.settingsThemeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(l10n.settingsThemeDark),
                  ),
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
          _SectionLabel(l10n.settingsAccountingSection),
          _SettingsCard(
            rows: [
              _SettingsRowData(
                icon: Icons.grid_view_rounded,
                title: l10n.settingsCategoryManagementTitle,
                subtitle: l10n.settingsCategoryCount(
                  categories.length,
                  subcategoryCount,
                ),
                onTap: () => context.push(AppRoutes.categoryManagement),
              ),
              _SettingsRowData(
                icon: Icons.dashboard_customize_outlined,
                title: l10n.settingsPlanningTitle,
                subtitle: l10n.settingsPlanningSubtitle,
                onTap: () => context.push(AppRoutes.planning),
              ),
              _SettingsRowData(
                icon: Icons.account_balance_wallet_outlined,
                title: l10n.settingsAccountManagementTitle,
                subtitle: l10n.settingsAccountManagementSubtitle,
                onTap: () => context.push(AppRoutes.accountManagement),
              ),
            ],
          ),
          _SectionLabel(l10n.settingsDataPrivacySection),
          _SettingsCard(
            rows: [
              _SettingsRowData(
                icon: _syncStatusIcon(
                  syncSummary?.status ?? SyncStatus.localOnly,
                ),
                title: l10n.settingsCloudSyncTitle,
                subtitle: _syncSummaryLabel(l10n, syncSummary),
                onTap: () => context.push(AppRoutes.syncStatus),
              ),
              if (session != null && !session.isCloudBacked)
                _SettingsRowData(
                  icon: Icons.cloud_queue_outlined,
                  title: l10n.settingsCloudIdentityTitle,
                  subtitle: FirebaseRuntime.isAvailable
                      ? l10n.settingsCloudIdentitySubtitle
                      : l10n.settingsCloudIdentityUnavailableSubtitle,
                  onTap: () => _enableCloudIdentity(context, ref),
                ),
              if (session != null && !session.isCloudBacked)
                _SettingsRowData(
                  icon: Icons.warning_amber_rounded,
                  title: l10n.settingsLocalRecoveryWarningTitle,
                  subtitle: l10n.settingsLocalRecoveryWarningMessage,
                  onTap: () => context.push(AppRoutes.csvTransfer),
                ),
              _SettingsRowData(
                icon: Icons.download_outlined,
                title: l10n.settingsDataTransferTitle,
                subtitle: l10n.settingsDataTransferSubtitle,
                onTap: () => context.push(AppRoutes.csvTransfer),
              ),
            ],
          ),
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
              title: Text(
                l10n.screenshotDetectionSettingTitle,
                style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
              ),
              subtitle: Text(
                l10n.screenshotDetectionSettingSubtitle,
                style: TextStyle(fontSize: 12.sp),
              ),
              value: screenshotDetectionEnabled,
              onChanged: (value) => ref
                  .read(screenshotDetectionSettingControllerProvider.notifier)
                  .setEnabled(value),
            ),
          ),
          _SectionLabel(l10n.settingsSecuritySectionTitle),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: CircleAvatar(
                    backgroundColor: AppColors.accentSoft,
                    foregroundColor: AppColors.accent,
                    child: Icon(Icons.fingerprint, size: 18.sp),
                  ),
                  title: Text(
                    l10n.appLockSettingTitle,
                    style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                  ),
                  subtitle: Text(
                    appLockState?.isSupported == false
                        ? l10n.appLockUnsupportedMessage
                        : l10n.appLockSettingSubtitle,
                    style: TextStyle(fontSize: 12.sp),
                  ),
                  value: appLockState?.isEnabled ?? false,
                  onChanged: appLockState == null || !appLockState.isSupported
                      ? null
                      : (value) async {
                          final result = await ref
                              .read(appLockControllerProvider.notifier)
                              .setEnabled(
                                value,
                                localizedReason: l10n.appLockReason,
                              );
                          if (!context.mounted ||
                              result == AppLockResult.success ||
                              result == AppLockResult.cancelled) {
                            return;
                          }
                          final message = result == AppLockResult.unavailable
                              ? l10n.appLockUnsupportedMessage
                              : l10n.appLockAuthenticationFailed;
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(message)));
                        },
                ),
                if (appLockState?.isEnabled == true) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.accentSoft,
                      foregroundColor: AppColors.accent,
                      child: Icon(Icons.timer_outlined, size: 18.sp),
                    ),
                    title: Text(
                      l10n.appLockTimeoutTitle,
                      style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
                    ),
                    subtitle: Text(
                      _appLockTimeoutLabel(l10n, appLockState!.timeout),
                      style: TextStyle(fontSize: 12.sp),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _selectAppLockTimeout(
                      context,
                      ref,
                      appLockState.timeout,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 8.h),
          _SettingsCard(
            rows: [
              _SettingsRowData(
                icon: Icons.gpp_good_outlined,
                title: l10n.raspSettingTitle,
                subtitle: _raspStatusLabel(l10n, raspState),
                trailing: raspState?.detectedThreats.isNotEmpty == true
                    ? raspState!.detectedThreats.length.toString()
                    : null,
                onTap: raspState == null
                    ? null
                    : () => _showRaspDetails(context, raspState),
              ),
            ],
          ),
          _SectionLabel(l10n.settingsUsageSection),
          _SettingsCard(
            rows: [
              _SettingsRowData(
                icon: Icons.edit_outlined,
                title: l10n.settingsOfflineAccountingTitle,
                subtitle: l10n.settingsOfflineAccountingSubtitle,
                trailing: l10n.settingsEnabledLabel,
              ),
              _SettingsRowData(
                icon: Icons.center_focus_weak_outlined,
                title: l10n.settingsOcrTitle,
                subtitle: FirebaseRuntime.isAvailable
                    ? l10n.settingsOcrAvailableSubtitle
                    : l10n.settingsOcrUnavailableSubtitle,
                trailing: FirebaseRuntime.isAvailable
                    ? l10n.settingsEnabledLabel
                    : l10n.settingsRequiresFirebaseLabel,
                onTap: () => _showCloudFeatureInfo(context),
              ),
              _SettingsRowData(
                icon: Icons.sync_disabled_outlined,
                title: l10n.settingsBankSyncTitle,
                subtitle: l10n.settingsBankSyncSubtitle,
                trailing: l10n.settingsNotProvidedLabel,
              ),
            ],
          ),
          _SectionLabel(l10n.settingsAboutSection),
          _SettingsCard(
            rows: [
              _SettingsRowData(
                icon: Icons.favorite_border,
                title: l10n.settingsDataAutonomyTitle,
                subtitle: l10n.settingsDataAutonomySubtitle,
                onTap: () => context.push(AppRoutes.csvTransfer),
              ),
              _SettingsRowData(
                icon: Icons.logout,
                title: l10n.settingsSignOutTitle,
                subtitle: l10n.settingsSignOutSubtitle,
                danger: true,
                onTap: () async {
                  await ref.read(authControllerProvider.notifier).signOut();
                  if (context.mounted) context.go(AppRoutes.login);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _raspStatusLabel(AppLocalizations l10n, RaspState? state) {
    if (state == null) {
      return l10n.raspStatusStarting;
    }
    if (!state.isSupported) {
      return l10n.raspStatusUnsupported;
    }
    if (state.startFailed) {
      return l10n.raspStatusFailed;
    }
    if (state.detectedThreats.isNotEmpty) {
      return l10n.raspStatusIssues(state.detectedThreats.length);
    }
    return l10n.raspStatusNormal;
  }

  String _appLockTimeoutLabel(AppLocalizations l10n, AppLockTimeout timeout) {
    return switch (timeout) {
      AppLockTimeout.immediately => l10n.appLockTimeoutImmediately,
      AppLockTimeout.thirtySeconds => l10n.appLockTimeoutThirtySeconds,
      AppLockTimeout.oneMinute => l10n.appLockTimeoutOneMinute,
      AppLockTimeout.fiveMinutes => l10n.appLockTimeoutFiveMinutes,
    };
  }

  Future<void> _selectAppLockTimeout(
    BuildContext context,
    WidgetRef ref,
    AppLockTimeout current,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showDialog<AppLockTimeout>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.appLockTimeoutDialogTitle),
        children: [
          for (final timeout in AppLockTimeout.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, timeout),
              child: Row(
                children: [
                  Icon(
                    timeout == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  SizedBox(width: 12.w),
                  Text(_appLockTimeoutLabel(l10n, timeout)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    await ref.read(appLockControllerProvider.notifier).setTimeout(selected);
  }

  String _syncSummaryLabel(AppLocalizations l10n, SyncSummary? summary) {
    if (summary == null) {
      return l10n.settingsSyncStatusLoading;
    }
    final status = switch (summary.status) {
      SyncStatus.unavailable => l10n.syncStatusUnavailable,
      SyncStatus.localOnly => l10n.syncStatusLocalOnly,
      SyncStatus.offline => l10n.syncStatusOffline,
      SyncStatus.queued => l10n.syncStatusQueued,
      SyncStatus.idle => l10n.syncStatusIdle,
      SyncStatus.syncing => l10n.syncStatusSyncing,
      SyncStatus.conflict => l10n.syncStatusConflict,
      SyncStatus.error => l10n.syncStatusError,
    };
    return summary.pendingCount == 0
        ? status
        : l10n.settingsSyncStatusWithPending(status, summary.pendingCount);
  }

  IconData _syncStatusIcon(SyncStatus status) {
    return switch (status) {
      SyncStatus.unavailable => Icons.cloud_off_outlined,
      SyncStatus.localOnly => Icons.cloud_queue_outlined,
      SyncStatus.offline => Icons.wifi_off_outlined,
      SyncStatus.queued => Icons.cloud_upload_outlined,
      SyncStatus.idle => Icons.cloud_done_outlined,
      SyncStatus.syncing => Icons.cloud_sync_outlined,
      SyncStatus.conflict => Icons.compare_arrows,
      SyncStatus.error => Icons.error_outline,
    };
  }

  Future<void> _enableCloudIdentity(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(authControllerProvider.notifier).enableCloudIdentity();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsCloudIdentityEnabledMessage)),
      );
    } on CloudIdentityUnavailableException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.loginFirebaseUnavailableMessage)),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsCloudIdentityFailedMessage)),
      );
    }
  }

  Future<void> _showRaspDetails(BuildContext context, RaspState state) async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.raspDetailsTitle),
        content: state.detectedThreats.isEmpty
            ? Text(_raspStatusLabel(l10n, state))
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.raspDetailsMessage),
                  SizedBox(height: 12.h),
                  for (final threat in state.detectedThreats)
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: Text('- ${_threatLabel(l10n, threat)}'),
                    ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.categoryDialogCancel),
          ),
        ],
      ),
    );
  }

  Future<void> _showCloudFeatureInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsOcrTitle),
        content: Text(
          FirebaseRuntime.isAvailable
              ? l10n.settingsOcrAvailableMessage
              : l10n.settingsOcrConfigurationMessage,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.categoryDialogCancel),
          ),
        ],
      ),
    );
  }

  String _threatLabel(AppLocalizations l10n, SecurityThreat threat) {
    return switch (threat) {
      SecurityThreat.hooks => l10n.raspThreatHooks,
      SecurityThreat.debugger => l10n.raspThreatDebugger,
      SecurityThreat.noPasscode => l10n.raspThreatNoPasscode,
      SecurityThreat.simulator => l10n.raspThreatSimulator,
      SecurityThreat.appIntegrity => l10n.raspThreatAppIntegrity,
      SecurityThreat.obfuscation => l10n.raspThreatObfuscation,
      SecurityThreat.deviceBinding => l10n.raspThreatDeviceBinding,
      SecurityThreat.unofficialStore => l10n.raspThreatUnofficialStore,
      SecurityThreat.privilegedAccess => l10n.raspThreatPrivilegedAccess,
      SecurityThreat.secureHardwareUnavailable => l10n.raspThreatSecureHardware,
      SecurityThreat.systemVpn => l10n.raspThreatSystemVpn,
      SecurityThreat.developerMode => l10n.raspThreatDeveloperMode,
      SecurityThreat.adbEnabled => l10n.raspThreatAdb,
      SecurityThreat.malware => l10n.raspThreatMalware,
      SecurityThreat.screenRecording => l10n.raspThreatScreenRecording,
      SecurityThreat.multipleInstances => l10n.raspThreatMultipleInstances,
      SecurityThreat.insecureWifi => l10n.raspThreatInsecureWifi,
      SecurityThreat.timeSpoofing => l10n.raspThreatTimeSpoofing,
      SecurityThreat.locationSpoofing => l10n.raspThreatLocationSpoofing,
      SecurityThreat.automation => l10n.raspThreatAutomation,
    };
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 18.h, 4.w, 8.h),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.sp,
          color: AppColors.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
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
              title: Text(
                row.title,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: row.danger ? AppColors.danger : AppColors.ink,
                ),
              ),
              subtitle: Text(row.subtitle, style: TextStyle(fontSize: 12.sp)),
              trailing: row.trailing != null
                  ? Text(
                      row.trailing!,
                      style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                    )
                  : row.onTap != null
                  ? Icon(
                      Icons.chevron_right,
                      color: AppColors.muted,
                      size: 20.sp,
                    )
                  : null,
              onTap: row.onTap,
            ),
        ],
      ),
    );
  }
}
