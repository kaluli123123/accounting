import '../../accounts/domain/account.dart';
import '../../transactions/domain/transaction.dart';
import 'cash_flow_rule.dart';

/// 预测明细，保留规则引用以便每个数字都能追溯来源。
class ForecastOccurrence {
  const ForecastOccurrence({
    required this.ruleId,
    required this.ruleName,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.occursOn,
  });

  final String ruleId;
  final String ruleName;
  final TransactionType type;
  final double amount;
  final String currencyCode;
  final DateTime occursOn;
}

/// 单一币种的 30 天预测；不同币种不做无权威汇率的相加。
class CurrencyForecast {
  const CurrencyForecast({
    required this.currencyCode,
    required this.currentBalance,
    required this.plannedIncome,
    required this.plannedExpense,
    required this.occurrences,
  });

  final String currencyCode;
  final double currentBalance;
  final double plannedIncome;
  final double plannedExpense;
  final List<ForecastOccurrence> occurrences;

  double get projectedBalance =>
      currentBalance + plannedIncome - plannedExpense;
}

/// 根据真实账户余额和启用的计划规则生成指定日期范围内的分币种预测。
List<CurrencyForecast> buildCashFlowForecast({
  required List<Account> accounts,
  required List<CashFlowRule> rules,
  required DateTime rangeStart,
  required DateTime rangeEnd,
}) {
  final occurrences =
      rules
          .where((rule) => rule.isActive)
          .expand((rule) => _occurrencesForRule(rule, rangeStart, rangeEnd))
          .toList()
        ..sort((left, right) => left.occursOn.compareTo(right.occursOn));
  final currencies = {
    for (final account in accounts) account.currencyCode,
    for (final occurrence in occurrences) occurrence.currencyCode,
  }.toList()..sort();

  return [
    for (final currency in currencies)
      CurrencyForecast(
        currencyCode: currency,
        currentBalance: accounts
            .where((account) => account.currencyCode == currency)
            .fold(0, (total, account) => total + account.balance),
        plannedIncome: occurrences
            .where(
              (occurrence) =>
                  occurrence.currencyCode == currency &&
                  occurrence.type == TransactionType.income,
            )
            .fold(0, (total, occurrence) => total + occurrence.amount),
        plannedExpense: occurrences
            .where(
              (occurrence) =>
                  occurrence.currencyCode == currency &&
                  occurrence.type == TransactionType.expense,
            )
            .fold(0, (total, occurrence) => total + occurrence.amount),
        occurrences: occurrences
            .where((occurrence) => occurrence.currencyCode == currency)
            .toList(),
      ),
  ];
}

Iterable<ForecastOccurrence> _occurrencesForRule(
  CashFlowRule rule,
  DateTime rangeStart,
  DateTime rangeEnd,
) sync* {
  // 计划表单收集的是"日期"而不是具体时刻；统一归零时间，避免当天较晚创建的
  // 月度/年度计划把当天 00:00 的首个候选误判为早于起始时间。
  final ruleStart = DateTime(
    rule.startDate.year,
    rule.startDate.month,
    rule.startDate.day,
  );
  Iterable<DateTime> dates;
  switch (rule.frequency) {
    case CashFlowFrequency.once:
      dates = [ruleStart];
    case CashFlowFrequency.weekly:
      final daysUntilRange = rangeStart.difference(ruleStart).inDays;
      final skippedWeeks = daysUntilRange <= 0
          ? 0
          : (daysUntilRange / 7).ceil();
      dates = Iterable.generate(
        8,
        (index) => ruleStart.add(Duration(days: (skippedWeeks + index) * 7)),
      );
    case CashFlowFrequency.monthly:
      final anchorMonth = ruleStart.year * 12 + ruleStart.month - 1;
      final rangeMonth = rangeStart.year * 12 + rangeStart.month - 1;
      final skippedMonths = rangeMonth > anchorMonth
          ? rangeMonth - anchorMonth
          : 0;
      dates = Iterable.generate(3, (index) {
        final monthIndex = anchorMonth + skippedMonths + index;
        final year = monthIndex ~/ 12;
        final month = monthIndex % 12 + 1;
        final day = ruleStart.day.clamp(1, _daysInMonth(year, month));
        return DateTime(year, month, day);
      });
    case CashFlowFrequency.yearly:
      final firstYear = rangeStart.year > ruleStart.year
          ? rangeStart.year
          : ruleStart.year;
      dates = Iterable.generate(2, (index) {
        final year = firstYear + index;
        final day = ruleStart.day.clamp(1, _daysInMonth(year, ruleStart.month));
        return DateTime(year, ruleStart.month, day);
      });
  }

  for (final date in dates) {
    if (date.isBefore(ruleStart) ||
        date.isBefore(rangeStart) ||
        !date.isBefore(rangeEnd)) {
      continue;
    }
    yield ForecastOccurrence(
      ruleId: rule.id,
      ruleName: rule.name,
      type: rule.type,
      amount: rule.amount,
      currencyCode: rule.currencyCode,
      occursOn: date,
    );
  }
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;
