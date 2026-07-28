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
  Iterable<DateTime> dates;
  switch (rule.frequency) {
    case CashFlowFrequency.once:
      dates = [rule.startDate];
    case CashFlowFrequency.weekly:
      final daysUntilRange = rangeStart.difference(rule.startDate).inDays;
      final skippedWeeks = daysUntilRange <= 0
          ? 0
          : (daysUntilRange / 7).ceil();
      dates = Iterable.generate(
        8,
        (index) =>
            rule.startDate.add(Duration(days: (skippedWeeks + index) * 7)),
      );
    case CashFlowFrequency.monthly:
      final anchorMonth = rule.startDate.year * 12 + rule.startDate.month - 1;
      final rangeMonth = rangeStart.year * 12 + rangeStart.month - 1;
      final skippedMonths = rangeMonth > anchorMonth
          ? rangeMonth - anchorMonth
          : 0;
      dates = Iterable.generate(3, (index) {
        final monthIndex = anchorMonth + skippedMonths + index;
        final year = monthIndex ~/ 12;
        final month = monthIndex % 12 + 1;
        final day = rule.startDate.day.clamp(1, _daysInMonth(year, month));
        return DateTime(year, month, day);
      });
    case CashFlowFrequency.yearly:
      final firstYear = rangeStart.year > rule.startDate.year
          ? rangeStart.year
          : rule.startDate.year;
      dates = Iterable.generate(2, (index) {
        final year = firstYear + index;
        final day = rule.startDate.day.clamp(
          1,
          _daysInMonth(year, rule.startDate.month),
        );
        return DateTime(year, rule.startDate.month, day);
      });
  }

  for (final date in dates) {
    if (date.isBefore(rule.startDate) ||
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
