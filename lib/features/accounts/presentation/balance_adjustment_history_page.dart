import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/account_providers.dart';
import '../domain/account.dart';
import 'account_display_name.dart';

/// 余额调整记录查看页：跨所有账户的手动余额修改历史，按时间倒序展示
/// (账户名 + 调整时间 + "旧值 -> 新值" + 增减金额 + 操作人)。
class BalanceAdjustmentHistoryPage extends ConsumerWidget {
  const BalanceAdjustmentHistoryPage({super.key});

  String _formatDateTime(BuildContext context, DateTime dateTime) {
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatMediumDate(dateTime)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(dateTime))}';
  }

  String _money(BuildContext context, String currencyCode, double amount) {
    return NumberFormat.simpleCurrency(
      name: currencyCode,
      locale: Localizations.localeOf(context).toLanguageTag(),
    ).format(amount);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final historyAsync = ref.watch(balanceAdjustmentHistoryProvider);
    final accountsAsync = ref.watch(accountListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.balanceAdjustmentHistoryPageTitle)),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Text(
            l10n.balanceAdjustmentHistoryLoadErrorMessage(e.toString()),
          ),
        ),
        data: (history) {
          final accountNames = <String, String>{
            for (final account in accountsAsync.value ?? const <Account>[])
              account.id: accountDisplayName(l10n, account),
          };

          if (history.isEmpty) {
            return Center(
              child: Text(
                l10n.balanceAdjustmentHistoryEmptyMessage,
                style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.all(16.w),
            itemCount: history.length,
            separatorBuilder: (context, index) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              final adjustment = history[index];
              final accountName =
                  accountNames[adjustment.accountId] ?? adjustment.accountId;
              final isIncrease = adjustment.deltaAmount >= 0;
              final formattedDelta = _money(
                context,
                adjustment.currencyCode,
                adjustment.deltaAmount,
              );
              final deltaText = isIncrease
                  ? '+$formattedDelta'
                  : formattedDelta;

              return Card(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            accountName,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            deltaText,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: isIncrease
                                  ? AppColors.accent
                                  : AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        l10n.balanceAdjustmentDetailLine(
                          _money(
                            context,
                            adjustment.currencyCode,
                            adjustment.previousBalance,
                          ),
                          _money(
                            context,
                            adjustment.currencyCode,
                            adjustment.newBalance,
                          ),
                          adjustment.operatorLabel,
                        ),
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.sp,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        _formatDateTime(context, adjustment.adjustedAt),
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 11.sp,
                        ),
                      ),
                      if (adjustment.note?.isNotEmpty == true) ...[
                        SizedBox(height: 4.h),
                        Text(
                          l10n.balanceAdjustmentNoteLine(adjustment.note!),
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
