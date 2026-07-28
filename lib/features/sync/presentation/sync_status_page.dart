import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../application/sync_controller.dart';
import '../domain/sync_models.dart';

class SyncStatusPage extends ConsumerWidget {
  const SyncStatusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final summaryAsync = ref.watch(syncControllerProvider);
    final summary = summaryAsync.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncStatusTitle)),
      body: summary == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _StatusSummary(summary: summary),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed:
                          summary.status == SyncStatus.syncing ||
                              summary.status == SyncStatus.unavailable ||
                              summary.status == SyncStatus.localOnly
                          ? null
                          : () => _runAction(
                              context,
                              ref
                                  .read(syncControllerProvider.notifier)
                                  .synchronizeNow,
                            ),
                      icon: const Icon(Icons.sync),
                      label: Text(l10n.syncNowButton),
                    ),
                    OutlinedButton.icon(
                      onPressed:
                          summary.status == SyncStatus.syncing ||
                              summary.status == SyncStatus.unavailable ||
                              summary.status == SyncStatus.localOnly
                          ? null
                          : () => _runAction(
                              context,
                              ref
                                  .read(syncControllerProvider.notifier)
                                  .retryFailed,
                            ),
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.syncRetryButton),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  l10n.syncConflictsTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<SyncConflict>>(
                  future: ref
                      .read(syncControllerProvider.notifier)
                      .loadConflicts(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Text(l10n.syncActionFailedGeneric);
                    }
                    final conflicts = snapshot.data ?? const [];
                    if (conflicts.isEmpty) {
                      return Text(l10n.syncNoConflicts);
                    }
                    return Column(
                      children: [
                        for (final conflict in conflicts)
                          _ConflictRow(conflict: conflict),
                      ],
                    );
                  },
                ),
              ],
            ),
    );
  }

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Sync action failed: $error');
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.syncActionFailedGeneric)));
    }
  }
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.summary});

  final SyncSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_statusIcon(summary.status), color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusLabel(l10n, summary.status),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.syncPendingCount(summary.pendingCount)),
            const SizedBox(height: 6),
            Text(l10n.syncConflictCount(summary.conflictCount)),
            if (summary.lastError != null) ...[
              const SizedBox(height: 10),
              Text(
                l10n.syncLastErrorGeneric,
                style: TextStyle(color: colors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConflictRow extends ConsumerWidget {
  const _ConflictRow({required this.conflict});

  final SyncConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.syncConflictEntity(
                  _entityLabel(l10n, conflict.entityType),
                  conflict.entityId,
                ),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton(
                    onPressed: () => _resolve(
                      context,
                      ref,
                      SyncConflictResolution.keepLocal,
                    ),
                    child: Text(l10n.syncKeepLocalButton),
                  ),
                  FilledButton(
                    onPressed: () => _resolve(
                      context,
                      ref,
                      SyncConflictResolution.useRemote,
                    ),
                    child: Text(l10n.syncUseRemoteButton),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    SyncConflictResolution resolution,
  ) async {
    try {
      await ref
          .read(syncControllerProvider.notifier)
          .resolveConflict(conflict.id, resolution);
    } catch (error) {
      debugPrint('Sync conflict resolution failed: $error');
      if (!context.mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.syncActionFailedGeneric)));
    }
  }
}

String _statusLabel(AppLocalizations l10n, SyncStatus status) {
  return switch (status) {
    SyncStatus.unavailable => l10n.syncStatusUnavailable,
    SyncStatus.localOnly => l10n.syncStatusLocalOnly,
    SyncStatus.offline => l10n.syncStatusOffline,
    SyncStatus.queued => l10n.syncStatusQueued,
    SyncStatus.idle => l10n.syncStatusIdle,
    SyncStatus.syncing => l10n.syncStatusSyncing,
    SyncStatus.conflict => l10n.syncStatusConflict,
    SyncStatus.error => l10n.syncStatusError,
  };
}

IconData _statusIcon(SyncStatus status) {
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

String _entityLabel(AppLocalizations l10n, SyncEntityType type) {
  return switch (type) {
    SyncEntityType.account => l10n.syncEntityAccount,
    SyncEntityType.category => l10n.syncEntityCategory,
    SyncEntityType.subcategory => l10n.syncEntitySubcategory,
    SyncEntityType.transaction => l10n.syncEntityTransaction,
    SyncEntityType.attachment => l10n.syncEntityAttachment,
    SyncEntityType.budget => l10n.syncEntityBudget,
    SyncEntityType.balanceAdjustment => l10n.syncEntityBalanceAdjustment,
    SyncEntityType.transactionTemplate => l10n.syncEntityTransactionTemplate,
    SyncEntityType.cashFlowRule => l10n.syncEntityCashFlowRule,
    SyncEntityType.fullLedger => l10n.syncEntityFullLedger,
  };
}
