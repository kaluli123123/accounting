import 'package:flutter/material.dart';

/// 首页/报表"周/月/季度/年/自定义"筛选的统一起止时间计算，两个页面必须
/// 用同一套规则，避免筛选口径不一致。`end` 是半开区间的上界(不含)，
/// 配合 drift 查询的 `occurredAt < end` 语义。
class PeriodRange {
  const PeriodRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  factory PeriodRange.of(String rangeKey, {DateTimeRange? customRange}) {
    final now = DateTime.now();
    switch (rangeKey) {
      case 'week':
        final today = DateTime(now.year, now.month, now.day);
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return PeriodRange(start: weekStart, end: weekStart.add(const Duration(days: 7)));
      case 'quarter':
        final quarterStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
        return PeriodRange(
          start: DateTime(now.year, quarterStartMonth),
          end: DateTime(now.year, quarterStartMonth + 3),
        );
      case 'year':
        return PeriodRange(start: DateTime(now.year), end: DateTime(now.year + 1));
      case 'custom':
        if (customRange != null) {
          final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
          final end = DateTime(customRange.end.year, customRange.end.month, customRange.end.day)
              .add(const Duration(days: 1));
          return PeriodRange(start: start, end: end);
        }
        return PeriodRange(start: DateTime(now.year, now.month), end: DateTime(now.year, now.month + 1));
      case 'month':
      default:
        return PeriodRange(start: DateTime(now.year, now.month), end: DateTime(now.year, now.month + 1));
    }
  }
}
