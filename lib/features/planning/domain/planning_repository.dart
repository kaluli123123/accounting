import 'cash_flow_rule.dart';
import 'transaction_template.dart';

/// 模板与现金流计划的本地持久化抽象。
abstract interface class PlanningRepository {
  Stream<List<TransactionTemplate>> watchTemplates();

  Future<TransactionTemplate> createTemplate(TransactionTemplateDraft draft);

  Future<void> updateTemplate(String id, TransactionTemplateDraft draft);

  Future<void> setTemplateActive(String id, bool isActive);

  Stream<List<CashFlowRule>> watchRules();

  Future<CashFlowRule> createRule(CashFlowRuleDraft draft);

  Future<void> updateRule(String id, CashFlowRuleDraft draft);

  Future<void> setRuleActive(String id, bool isActive);
}
