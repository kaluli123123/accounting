import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../../accounts/application/account_providers.dart';
import '../domain/cash_flow_forecast.dart';
import '../domain/cash_flow_rule.dart';
import '../domain/planning_repository.dart';
import '../domain/transaction_template.dart';

part 'planning_providers.g.dart';

/// 记账模板列表及其写操作，底层变化会通过 Drift 流自动刷新。
@Riverpod(keepAlive: true)
class TransactionTemplateList extends _$TransactionTemplateList {
  PlanningRepository get _repository => getIt<PlanningRepository>();

  @override
  Stream<List<TransactionTemplate>> build() => _repository.watchTemplates();

  Future<void> create(TransactionTemplateDraft draft) =>
      _repository.createTemplate(draft);

  Future<void> edit(String id, TransactionTemplateDraft draft) =>
      _repository.updateTemplate(id, draft);

  Future<void> setActive(String id, bool isActive) =>
      _repository.setTemplateActive(id, isActive);
}

/// 现金流计划列表及其写操作；计划只用于预测，不会自动生成正式交易。
@Riverpod(keepAlive: true)
class CashFlowRuleList extends _$CashFlowRuleList {
  PlanningRepository get _repository => getIt<PlanningRepository>();

  @override
  Stream<List<CashFlowRule>> build() => _repository.watchRules();

  Future<void> create(CashFlowRuleDraft draft) => _repository.createRule(draft);

  Future<void> edit(String id, CashFlowRuleDraft draft) =>
      _repository.updateRule(id, draft);

  Future<void> setActive(String id, bool isActive) =>
      _repository.setRuleActive(id, isActive);
}

/// 以今天为起点生成未来 30 天预测；币种分组，且保留每条规则明细。
@riverpod
Future<List<CurrencyForecast>> cashFlowForecast(Ref ref) async {
  // 直接观察 AsyncValue，确保 Drift 流后续推送账户或计划变更时重新计算；
  // `.future` 只负责首次加载，不能单独承担持续订阅。
  final accountsAsync = ref.watch(accountListProvider);
  final rulesAsync = ref.watch(cashFlowRuleListProvider);
  final accounts =
      accountsAsync.value ??
      await ref.read(accountListProvider.future) ??
      const [];
  final rules =
      rulesAsync.value ??
      await ref.read(cashFlowRuleListProvider.future) ??
      const [];
  final now = DateTime.now();
  final rangeStart = DateTime(now.year, now.month, now.day);
  return buildCashFlowForecast(
    accounts: accounts,
    rules: rules,
    rangeStart: rangeStart,
    rangeEnd: rangeStart.add(const Duration(days: 30)),
  );
}
