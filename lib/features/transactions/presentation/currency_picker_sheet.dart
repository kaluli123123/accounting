import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';

/// 币种可选项：还没有接汇率服务(见 CLAUDE.md"尚未完成"一节)，
/// rateToBase 是相对当前选中币种的占位汇率，只用于picker 里展示。
class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.name,
    required this.symbol,
    required this.flag,
    required this.rateToBase,
  });

  final String code;
  final String name;
  final String symbol;
  final String flag;
  final double rateToBase;
}

const currencyOptions = <CurrencyOption>[
  CurrencyOption(
    code: 'CNY',
    name: '人民币',
    symbol: '¥',
    flag: '🇨🇳',
    rateToBase: 1,
  ),
  CurrencyOption(
    code: 'USD',
    name: '美元',
    symbol: '\$',
    flag: '🇺🇸',
    rateToBase: 7.15,
  ),
  CurrencyOption(
    code: 'EUR',
    name: '欧元',
    symbol: '€',
    flag: '🇪🇺',
    rateToBase: 8.14,
  ),
  CurrencyOption(
    code: 'GBP',
    name: '英镑',
    symbol: '£',
    flag: '🇬🇧',
    rateToBase: 9.52,
  ),
];

/// "选择货币"底部弹窗：当前选中币种置顶高亮且不显示汇率，
/// 其余按"代码/当前币种代码 汇率"展示，对齐原型 currency-picker 截图布局。
/// 返回用户选中的币种 code；取消选择返回 null。
Future<String?> showCurrencyPicker(BuildContext context, String currentCode) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) => _CurrencyPickerContent(currentCode: currentCode),
  );
}

class _CurrencyPickerContent extends StatelessWidget {
  const _CurrencyPickerContent({required this.currentCode});

  final String currentCode;

  void _showPlaceholder(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ordered = [
      currencyOptions.firstWhere((c) => c.code == currentCode),
      for (final c in currencyOptions)
        if (c.code != currentCode) c,
    ];
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Padding(
        padding: EdgeInsets.all(18.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => _showPlaceholder(context, '刷新汇率'),
                  child: Text('刷新汇率', style: TextStyle(fontSize: 13.sp)),
                ),
                Expanded(
                  child: Text(
                    '选择货币',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _showPlaceholder(context, '添加新币种'),
                  child: Text('添加', style: TextStyle(fontSize: 13.sp)),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Expanded(
              child: ListView.separated(
                itemCount: ordered.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1.h, color: AppColors.line),
                itemBuilder: (context, index) {
                  final option = ordered[index];
                  final selected = option.code == currentCode;
                  return _CurrencyTile(
                    option: option,
                    selected: selected,
                    baseCode: currentCode,
                    onTap: () => Navigator.of(context).pop(option.code),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.option,
    required this.selected,
    required this.baseCode,
    required this.onTap,
  });

  final CurrencyOption option;
  final bool selected;
  final String baseCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? AppColors.accentSoft : Colors.transparent,
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16.r,
              backgroundColor: const Color(0xFFF1F1F1),
              child: Text(option.flag, style: TextStyle(fontSize: 16.sp)),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                option.name,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            if (!selected) ...[
              Text(
                '${option.code}/$baseCode',
                style: TextStyle(fontSize: 12.sp, color: AppColors.muted),
              ),
              SizedBox(width: 8.w),
              Text(
                option.rateToBase.toStringAsFixed(4),
                style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
              ),
              SizedBox(width: 8.w),
            ],
            Icon(Icons.drag_handle, color: AppColors.muted, size: 18.sp),
          ],
        ),
      ),
    );
  }
}
