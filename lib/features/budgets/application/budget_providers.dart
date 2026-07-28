import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';

part 'budget_providers.g.dart';

/// 预算 + 当前自然月已花费金额的组合视图，UI 层直接消费这个结果，
/// 不用自己拼两个 provider 的数据。
class BudgetWithSpent {
  const BudgetWithSpent({required this.budget, required this.spentAmount});

  final Budget budget;
  final double spentAmount;

  double get remaining => budget.amountLimit - spentAmount;
}

/// 预算列表状态：`已花费`必须同时对"预算本身变化"和"新增/修改交易"都
/// 保持响应式，所以这里手动合并 `BudgetRepository.watchAll()` 和当前
/// 自然月的 `TransactionRepository.watchByDateRange()` 两个流，而不是
/// 只在预算流更新时才重算一次(那样记一笔之后预算页不会自动刷新)。
@Riverpod(keepAlive: true)
class BudgetList extends _$BudgetList {
  BudgetRepository get _repository => getIt<BudgetRepository>();

  @override
  Stream<List<BudgetWithSpent>> build() {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);
    final transactionRepository = getIt<TransactionRepository>();

    late final StreamController<List<BudgetWithSpent>> controller;
    List<Budget>? latestBudgets;
    List<Transaction>? latestTransactions;
    StreamSubscription<List<Budget>>? budgetSub;
    StreamSubscription<List<Transaction>>? transactionSub;

    void emit() {
      final budgets = latestBudgets;
      final transactions = latestTransactions;
      if (budgets == null || transactions == null) return;
      final result = budgets.map((budget) {
        final spent = transactions
            .where(
              (t) =>
                  t.type == TransactionType.expense &&
                  t.categoryId == budget.categoryId &&
                  t.currencyCode == budget.currencyCode,
            )
            .fold(0.0, (sum, t) => sum + t.amount);
        return BudgetWithSpent(budget: budget, spentAmount: spent);
      }).toList();
      controller.add(result);
    }

    controller = StreamController<List<BudgetWithSpent>>(
      onListen: () {
        budgetSub = _repository.watchAll().listen((budgets) {
          latestBudgets = budgets;
          emit();
        });
        transactionSub = transactionRepository
            .watchByDateRange(monthStart, monthEnd)
            .listen((txns) {
              latestTransactions = txns;
              emit();
            });
      },
      onCancel: () async {
        await budgetSub?.cancel();
        await transactionSub?.cancel();
      },
    );
    ref.onDispose(controller.close);
    return controller.stream;
  }

  Future<void> createBudget({
    required String categoryId,
    required double amountLimit,
    required String currencyCode,
  }) async {
    await _repository.createBudget(
      categoryId: categoryId,
      amountLimit: amountLimit,
      currencyCode: currencyCode,
    );
  }

  Future<void> updateBudget(
    String budgetId,
    double amountLimit,
    String currencyCode,
  ) async {
    await _repository.updateBudget(budgetId, amountLimit, currencyCode);
  }

  Future<void> deleteBudget(String budgetId) async {
    await _repository.deleteBudget(budgetId);
  }
}
