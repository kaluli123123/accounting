import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/sharing/wechat_file_share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/period_range.dart';
import '../application/excel_export_providers.dart';

/// Excel 导出页：周/月/年/自定义时间范围 + 流水/预算/余额三个数据类型的
/// 勾选，调用 `ExcelExporter`(Task 14) 生成 `.xlsx` 字节后用 `share_plus`
/// 弹出系统分享面板；不在本地写临时文件，`XFile.fromData` 由 share_plus
/// 自己按需落盘到临时目录。
class ExcelExportPage extends ConsumerStatefulWidget {
  const ExcelExportPage({super.key});

  @override
  ConsumerState<ExcelExportPage> createState() => _ExcelExportPageState();
}

class _ExcelExportPageState extends ConsumerState<ExcelExportPage> {
  String _range = 'month';
  DateTimeRange? _customRange;
  bool _includeTransactions = true;
  bool _includeBudgets = true;
  bool _includeBalanceAdjustments = true;
  bool _exporting = false;

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _customRange,
    );
    if (picked != null) setState(() => _customRange = picked);
  }

  void _onRangeSelected(String? value) {
    if (value == null) return;
    setState(() => _range = value);
    if (value == 'custom') _pickCustomRange();
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _customRangeLabel(AppLocalizations l10n) {
    final range = _customRange;
    if (range == null) return l10n.excelExportPickCustomRangeLabel;
    return '${_fmtDate(range.start)} ~ ${_fmtDate(range.end)}';
  }

  Future<void> _handleExport() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_hasSelectedContent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.excelExportSelectAtLeastOneError)),
      );
      return;
    }

    setState(() => _exporting = true);
    try {
      final export = await _createExport();
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(export.bytes),
              mimeType:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              name: export.fileName,
            ),
          ],
          fileNameOverrides: [export.fileName],
        ),
      );
    } catch (e) {
      debugPrint('Excel export failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.excelExportFailedMessage)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _handleWeChatExport() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_hasSelectedContent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.excelExportSelectAtLeastOneError)),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final export = await _createExport();
      await const WeChatFileShareService().share(
        bytes: export.bytes,
        fileName: export.fileName,
      );
    } on WeChatFileShareException catch (error) {
      if (!mounted) return;
      final message = error.reason == WeChatFileShareFailure.launchRejected
          ? l10n.weChatFileShareLaunchFailedMessage
          : l10n.weChatFileShareUnavailableMessage;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      debugPrint('Excel WeChat share failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.excelExportFailedMessage)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  bool get _hasSelectedContent =>
      _includeTransactions || _includeBudgets || _includeBalanceAdjustments;

  Future<({List<int> bytes, String fileName})> _createExport() async {
    final period = PeriodRange.of(_range, customRange: _customRange);
    final bytes = await ref
        .read(excelExporterProvider)
        .export(
          start: period.start,
          end: period.end,
          includeTransactions: _includeTransactions,
          includeBudgets: _includeBudgets,
          includeBalanceAdjustments: _includeBalanceAdjustments,
        );
    return (
      bytes: bytes,
      fileName:
          'accounting_export_${_fmtDate(period.start)}_${_fmtDate(period.end)}.xlsx',
    );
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
      appBar: AppBar(title: Text(l10n.excelExportPageTitle)),
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Text(
            l10n.excelExportRangeSectionTitle,
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 8.h),
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownMenu<String>(
                    initialSelection: _range,
                    onSelected: _onRangeSelected,
                    dropdownMenuEntries: rangeLabels.entries
                        .map(
                          (e) =>
                              DropdownMenuEntry(value: e.key, label: e.value),
                        )
                        .toList(),
                  ),
                  if (_range == 'custom')
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _pickCustomRange,
                          child: Text(
                            _customRangeLabel(l10n),
                            style: TextStyle(fontSize: 13.sp),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 18.h),
          Text(
            l10n.excelExportDataSectionTitle,
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 8.h),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                CheckboxListTile(
                  title: Text(
                    l10n.excelExportTransactionsLabel,
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  value: _includeTransactions,
                  onChanged: (value) =>
                      setState(() => _includeTransactions = value ?? false),
                ),
                CheckboxListTile(
                  title: Text(
                    l10n.excelExportBudgetsLabel,
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  value: _includeBudgets,
                  onChanged: (value) =>
                      setState(() => _includeBudgets = value ?? false),
                ),
                CheckboxListTile(
                  title: Text(
                    l10n.excelExportBalanceLabel,
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  value: _includeBalanceAdjustments,
                  onChanged: (value) => setState(
                    () => _includeBalanceAdjustments = value ?? false,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          FilledButton(
            onPressed: _exporting ? null : _handleExport,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              minimumSize: Size(double.infinity, 48.h),
            ),
            child: _exporting
                ? SizedBox(
                    width: 20.w,
                    height: 20.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(l10n.excelExportButtonLabel),
          ),
          SizedBox(height: 8.h),
          OutlinedButton.icon(
            onPressed: _exporting ? null : _handleWeChatExport,
            style: OutlinedButton.styleFrom(
              minimumSize: Size(double.infinity, 48.h),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(l10n.weChatFileShareButton),
          ),
        ],
      ),
    );
  }
}
