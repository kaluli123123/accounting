import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/import_export/csv_transfer_service.dart';
import '../../../core/import_export/structured_backup_exporter.dart';
import '../../../core/router/app_router.dart';
import '../../../core/sharing/wechat_file_share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/period_range.dart';
import '../../transactions/domain/transaction.dart';
import '../application/csv_transfer_providers.dart';

/// CSV/Excel 数据迁移页：选择文件后先展示校验/查重预览，用户确认后才
/// 写入；历史批次可原子回滚，并提供稳定 CSV 格式的日期范围导出。
class CsvTransferPage extends ConsumerStatefulWidget {
  const CsvTransferPage({super.key});

  @override
  ConsumerState<CsvTransferPage> createState() => _CsvTransferPageState();
}

class _CsvTransferPageState extends ConsumerState<CsvTransferPage> {
  CsvImportPreview? _preview;
  StructuredBackupPreview? _backupPreview;
  late Future<List<ImportBatch>> _batches;
  String _range = 'month';
  DateTimeRange? _customRange;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _batches = ref.read(csvTransferServiceProvider).getImportBatches();
  }

  Future<void> _selectFile({required bool isExcel}) async {
    setState(() => _busy = true);
    try {
      final l10n = AppLocalizations.of(context)!;
      final csvType = XTypeGroup(
        label: l10n.fileTypeCsvLabel,
        extensions: const ['csv'],
        mimeTypes: const ['text/csv'],
      );
      final excelType = XTypeGroup(
        label: l10n.fileTypeExcelLabel,
        extensions: const ['xlsx'],
        mimeTypes: const [
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ],
      );
      final file = await openFile(
        acceptedTypeGroups: [isExcel ? excelType : csvType],
      );
      if (file == null) {
        return;
      }
      final service = ref.read(csvTransferServiceProvider);
      final bytes = await file.readAsBytes();
      final preview = isExcel
          ? await service.previewExcel(bytes, file.name)
          : await service.preview(bytes, file.name);
      if (mounted) {
        setState(() => _preview = preview);
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _commitImport() async {
    final preview = _preview;
    if (preview == null || preview.candidates.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    try {
      final batch = await ref.read(csvTransferServiceProvider).commit(preview);
      if (!mounted) {
        return;
      }
      setState(() {
        _preview = null;
        _batches = ref.read(csvTransferServiceProvider).getImportBatches();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            )!.csvImportSuccess(batch.transactionCount),
          ),
        ),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _rollback(ImportBatch batch) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.csvRollbackDialogTitle),
            content: Text(
              l10n.csvRollbackDialogMessage(batch.transactionCount),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l10n.categoryDialogCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l10n.csvRollbackConfirmButton),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(csvTransferServiceProvider).rollback(batch.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _batches = ref.read(csvTransferServiceProvider).getImportBatches();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.csvRollbackSuccess)));
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _customRange,
    );
    if (picked != null && mounted) {
      setState(() => _customRange = picked);
    }
  }

  void _selectRange(String? value) {
    if (value == null) {
      return;
    }
    setState(() => _range = value);
    if (value == 'custom') {
      _pickCustomRange();
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final period = PeriodRange.of(_range, customRange: _customRange);
      final bytes = await ref
          .read(csvTransferServiceProvider)
          .export(period.start, period.end);
      final fileName =
          'accounting_${_formatDate(period.start)}_${_formatDate(period.end)}.csv';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(bytes),
              mimeType: 'text/csv',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _exportToWeChat() async {
    setState(() => _busy = true);
    try {
      final period = PeriodRange.of(_range, customRange: _customRange);
      final bytes = await ref
          .read(csvTransferServiceProvider)
          .export(period.start, period.end);
      final fileName =
          'accounting_${_formatDate(period.start)}_${_formatDate(period.end)}.csv';
      await const WeChatFileShareService().share(
        bytes: bytes,
        fileName: fileName,
      );
    } on WeChatFileShareException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final message = error.reason == WeChatFileShareFailure.launchRejected
          ? l10n.weChatFileShareLaunchFailedMessage
          : l10n.weChatFileShareUnavailableMessage;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _exportStructuredBackup() async {
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(structuredBackupServiceProvider).export();
      final fileName = 'accounting_backup_${_formatDate(DateTime.now())}.json';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(bytes),
              mimeType: 'application/json',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// 选择 JSON 备份并执行完整格式、字段和跨表引用校验，只展示不写入。
  Future<void> _selectStructuredBackup() async {
    setState(() => _busy = true);
    try {
      final l10n = AppLocalizations.of(context)!;
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: l10n.structuredBackupFileTypeLabel,
            extensions: const ['json'],
            mimeTypes: const ['application/json'],
          ),
        ],
      );
      if (file == null) return;
      final preview = ref
          .read(structuredBackupServiceProvider)
          .preview(await file.readAsBytes());
      if (mounted) setState(() => _backupPreview = preview);
    } on FormatException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.structuredBackupInvalidMessage,
          ),
        ),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 二次确认后原子替换全部本地账本；恢复失败时数据库事务会完整回滚。
  Future<void> _restoreStructuredBackup() async {
    final preview = _backupPreview;
    if (preview == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.structuredBackupRestoreConfirmTitle),
            content: Text(l10n.structuredBackupRestoreConfirmMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l10n.categoryDialogCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l10n.structuredBackupRestoreConfirmButton),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(structuredBackupServiceProvider).restore(preview);
      if (!mounted) return;
      setState(() {
        _backupPreview = null;
        _preview = null;
        _batches = ref.read(csvTransferServiceProvider).getImportBatches();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.structuredBackupRestoreSuccess)),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.csvOperationFailed(error.toString()),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _formatBatchDate(BuildContext context, DateTime date) {
    final day = MaterialLocalizations.of(context).formatCompactDate(date);
    final time =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return '$day $time';
  }

  String _customRangeLabel(AppLocalizations l10n) {
    final range = _customRange;
    if (range == null) {
      return l10n.excelExportPickCustomRangeLabel;
    }
    return '${_formatDate(range.start)} ~ ${_formatDate(range.end)}';
  }

  String _issueMessage(AppLocalizations l10n, CsvImportIssue issue) {
    final value = issue.value ?? '';
    return switch (issue.code) {
      CsvImportIssueCode.missingRequiredHeaders => l10n.csvIssueMissingHeaders(
        value,
      ),
      CsvImportIssueCode.invalidColumnCount => l10n.csvIssueInvalidColumnCount,
      CsvImportIssueCode.invalidDate => l10n.csvIssueInvalidDate(value),
      CsvImportIssueCode.invalidType => l10n.csvIssueInvalidType(value),
      CsvImportIssueCode.invalidStatus => l10n.csvIssueInvalidStatus(value),
      CsvImportIssueCode.invalidAmount => l10n.csvIssueInvalidAmount(value),
      CsvImportIssueCode.invalidCurrency => l10n.csvIssueInvalidCurrency,
      CsvImportIssueCode.currencyMismatch => l10n.csvIssueCurrencyMismatch(
        value,
      ),
      CsvImportIssueCode.missingCategory => l10n.csvIssueMissingCategory,
      CsvImportIssueCode.unknownCategory => l10n.csvIssueUnknownCategory(value),
      CsvImportIssueCode.ambiguousCategory => l10n.csvIssueAmbiguousCategory(
        value,
      ),
      CsvImportIssueCode.missingAccount => l10n.csvIssueMissingAccount,
      CsvImportIssueCode.unknownAccount => l10n.csvIssueUnknownAccount(value),
      CsvImportIssueCode.ambiguousAccount => l10n.csvIssueAmbiguousAccount(
        value,
      ),
      CsvImportIssueCode.sameTransferAccount =>
        l10n.csvIssueSameTransferAccount,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rangeLabels = {
      'week': l10n.excelExportRangeWeekLabel,
      'month': l10n.excelExportRangeMonthLabel,
      'quarter': l10n.excelExportRangeQuarterLabel,
      'year': l10n.excelExportRangeYearLabel,
      'custom': l10n.excelExportRangeCustomLabel,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.csvTransferPageTitle)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          _SectionTitle(l10n.csvImportSectionTitle),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _selectFile(isExcel: false),
                        style: FilledButton.styleFrom(
                          minimumSize: Size(0, 48.h),
                        ),
                        icon: const Icon(Icons.file_open_outlined),
                        label: Text(l10n.csvSelectFileButton),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _busy
                            ? null
                            : () => _selectFile(isExcel: true),
                        style: FilledButton.styleFrom(
                          minimumSize: Size(0, 48.h),
                        ),
                        icon: const Icon(Icons.table_view_outlined),
                        label: Text(l10n.excelSelectFileButton),
                      ),
                    ],
                  ),
                  if (_preview case final preview?) ...[
                    SizedBox(height: 16.h),
                    Text(
                      preview.fileName,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      l10n.csvPreviewSummary(
                        preview.totalRows,
                        preview.importableCount,
                        preview.duplicateCount,
                        preview.failedCount,
                      ),
                      style: TextStyle(fontSize: 13.sp),
                    ),
                    for (final issue in preview.issues.take(5))
                      Padding(
                        padding: EdgeInsets.only(top: 6.h),
                        child: Text(
                          l10n.csvIssueLine(
                            issue.rowNumber,
                            _issueMessage(l10n, issue),
                          ),
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                    SizedBox(height: 14.h),
                    FilledButton(
                      onPressed: _busy || preview.candidates.isEmpty
                          ? null
                          : _commitImport,
                      style: FilledButton.styleFrom(minimumSize: Size(0, 48.h)),
                      child: Text(
                        l10n.csvConfirmImportButton(preview.importableCount),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: 20.h),
          _SectionTitle(l10n.csvRecentBatchesTitle),
          FutureBuilder<List<ImportBatch>>(
            future: _batches,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Text(l10n.csvOperationFailed(snapshot.error.toString()));
              }
              final batches = snapshot.data ?? const [];
              if (batches.isEmpty) {
                return Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Text(l10n.csvNoBatchesMessage),
                  ),
                );
              }
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final batch in batches)
                      ListTile(
                        leading: const Icon(Icons.history_outlined),
                        title: Text(
                          l10n.csvBatchSummary(
                            _formatBatchDate(context, batch.importedAt),
                            batch.transactionCount,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: l10n.csvRollbackTooltip,
                          onPressed: _busy ? null : () => _rollback(batch),
                          icon: const Icon(Icons.undo_rounded),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: 20.h),
          _SectionTitle(l10n.csvExportSectionTitle),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownMenu<String>(
                    initialSelection: _range,
                    onSelected: _selectRange,
                    dropdownMenuEntries: [
                      for (final entry in rangeLabels.entries)
                        DropdownMenuEntry(value: entry.key, label: entry.value),
                    ],
                  ),
                  if (_range == 'custom')
                    TextButton(
                      onPressed: _pickCustomRange,
                      child: Text(_customRangeLabel(l10n)),
                    ),
                  SizedBox(height: 10.h),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _export,
                    style: FilledButton.styleFrom(minimumSize: Size(0, 48.h)),
                    icon: const Icon(Icons.ios_share_outlined),
                    label: Text(l10n.csvExportButton),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _exportToWeChat,
                    style: OutlinedButton.styleFrom(minimumSize: Size(0, 48.h)),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(l10n.weChatFileShareButton),
                  ),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.excelExport),
                    style: TextButton.styleFrom(minimumSize: Size(0, 48.h)),
                    child: Text(l10n.csvOpenExcelExport),
                  ),
                  const Divider(height: 24),
                  Text(
                    l10n.structuredBackupDescription,
                    style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
                  ),
                  SizedBox(height: 8.h),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _exportStructuredBackup,
                    style: FilledButton.styleFrom(minimumSize: Size(0, 48.h)),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(l10n.structuredBackupButton),
                  ),
                  SizedBox(height: 8.h),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _selectStructuredBackup,
                    style: OutlinedButton.styleFrom(minimumSize: Size(0, 48.h)),
                    icon: const Icon(Icons.restore_outlined),
                    label: Text(l10n.structuredBackupSelectRestoreButton),
                  ),
                  if (_backupPreview case final preview?) ...[
                    SizedBox(height: 12.h),
                    Text(
                      l10n.structuredBackupPreviewSummary(
                        preview.counts['accounts'] ?? 0,
                        preview.counts['transactions'] ?? 0,
                        preview.counts['transactionAttachments'] ?? 0,
                        preview.counts['budgets'] ?? 0,
                        preview.counts['balanceAdjustments'] ?? 0,
                      ),
                      style: TextStyle(fontSize: 12.sp),
                    ),
                    SizedBox(height: 8.h),
                    FilledButton(
                      onPressed: _busy ? null : _restoreStructuredBackup,
                      style: FilledButton.styleFrom(minimumSize: Size(0, 48.h)),
                      child: Text(l10n.structuredBackupRestoreButton),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_busy) ...[
            SizedBox(height: 16.h),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text(
        text,
        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
      ),
    );
  }
}
