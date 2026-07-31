import 'package:excel/excel.dart';

import '../../features/accounts/domain/account_repository.dart';
import '../../features/budgets/domain/budget_repository.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../categories/domain/category_repository.dart';

/// Excel 导出服务：按给定时间范围把流水/预算/余额三类数据组装成一个
/// 多工作表 `.xlsx` 的字节数据，只有对应 include* 为 true 的工作表才会
/// 生成。只负责数据组装，不涉及文件落盘/分享(那部分在
/// `excel_export_page.dart`)，方便脱离 UI 单独验证工作表内容。
class ExcelExporter {
  ExcelExporter(
    this._transactionRepository,
    this._budgetRepository,
    this._accountRepository,
    this._categoryRepository,
  );

  final TransactionRepository _transactionRepository;
  final BudgetRepository _budgetRepository;
  final AccountRepository _accountRepository;
  final CategoryRepository _categoryRepository;

  static const _transactionTypeLabels = {
    TransactionType.expense: '支出',
    TransactionType.income: '收入',
    TransactionType.transfer: '转账',
    TransactionType.balanceAdjustment: '余额调整',
  };

  /// 生成导出用的 `.xlsx` 字节数据，`start`(含)到 `end`(不含)之间的数据。
  Future<List<int>> export({
    required DateTime start,
    required DateTime end,
    required bool includeTransactions,
    required bool includeBudgets,
    required bool includeBalanceAdjustments,
  }) async {
    final workbook = Excel.createExcel();
    final defaultSheetName = workbook.getDefaultSheet();

    if (includeTransactions) {
      await _writeTransactionsSheet(workbook, start, end);
    }
    if (includeBudgets) {
      await _writeBudgetsSheet(workbook, start, end);
    }
    if (includeBalanceAdjustments) {
      await _writeBalanceAdjustmentsSheet(workbook, start, end);
    }
    // Excel.createExcel() 自带一个默认空表("Sheet1")，三个目标工作表都是
    // 用 workbook['名字'] 单独创建的，所以要把这个默认表删掉，否则导出
    // 文件里会多出一个不相关的空表。delete() 在只剩一张表时是空操作，
    // 不会导致"全不勾选"时工作簿变成 0 张表。
    if (defaultSheetName != null) {
      workbook.delete(defaultSheetName);
    }

    return workbook.encode() ?? const <int>[];
  }

  Future<void> _writeTransactionsSheet(
    Excel workbook,
    DateTime start,
    DateTime end,
  ) async {
    final categoryNames = await _loadCategoryNames();
    final accountNames = await _loadAccountNames();
    final transactions = await _transactionRepository.getByDateRange(
      start,
      end,
    );

    final sheet = workbook['流水'];
    sheet.appendRow([
      TextCellValue('日期'),
      TextCellValue('类型'),
      TextCellValue('状态'),
      TextCellValue('币种'),
      TextCellValue('分类ID'),
      TextCellValue('分类'),
      TextCellValue('账户ID'),
      TextCellValue('账户'),
      TextCellValue('转出账户ID'),
      TextCellValue('转出账户'),
      TextCellValue('转入账户ID'),
      TextCellValue('转入账户'),
      TextCellValue('商家'),
      TextCellValue('备注'),
      TextCellValue('金额'),
    ]);
    for (final txn in transactions) {
      final isTransfer = txn.type == TransactionType.transfer;
      sheet.appendRow([
        // 保留完整时间，确保本应用导出的 Excel 再导入时能用同一指纹识别重复，
        // 避免日期截断到午夜后把已有流水误判成新记录。
        TextCellValue(txn.occurredAt.toIso8601String()),
        TextCellValue(_transactionTypeLabels[txn.type] ?? ''),
        TextCellValue(txn.status == TransactionStatus.settled ? '已结算' : '待处理'),
        TextCellValue(txn.currencyCode),
        TextCellValue(isTransfer ? '' : (txn.categoryId ?? '')),
        TextCellValue(isTransfer ? '' : (categoryNames[txn.categoryId] ?? '')),
        TextCellValue(isTransfer ? '' : (txn.accountId ?? '')),
        TextCellValue(isTransfer ? '' : (accountNames[txn.accountId] ?? '')),
        TextCellValue(isTransfer ? (txn.fromAccountId ?? '') : ''),
        TextCellValue(
          isTransfer ? (accountNames[txn.fromAccountId] ?? '') : '',
        ),
        TextCellValue(isTransfer ? (txn.toAccountId ?? '') : ''),
        TextCellValue(isTransfer ? (accountNames[txn.toAccountId] ?? '') : ''),
        TextCellValue(txn.merchant ?? ''),
        TextCellValue(txn.note ?? ''),
        DoubleCellValue(txn.amount),
      ]);
    }
  }

  Future<void> _writeBudgetsSheet(
    Excel workbook,
    DateTime start,
    DateTime end,
  ) async {
    final categoryNames = await _loadCategoryNames();
    final budgets = await _budgetRepository.getAll();

    final sheet = workbook['预算'];
    sheet.appendRow([
      TextCellValue('分类ID'),
      TextCellValue('分类'),
      TextCellValue('币种'),
      TextCellValue('额度'),
      TextCellValue('已花费'),
      TextCellValue('剩余'),
    ]);
    for (final budget in budgets) {
      final spent = await _transactionRepository.sumExpenseByCategory(
        budget.categoryId,
        budget.currencyCode,
        start,
        end,
      );
      sheet.appendRow([
        TextCellValue(budget.categoryId),
        TextCellValue(categoryNames[budget.categoryId] ?? budget.categoryId),
        TextCellValue(budget.currencyCode),
        DoubleCellValue(budget.amountLimit),
        DoubleCellValue(spent),
        DoubleCellValue(budget.amountLimit - spent),
      ]);
    }
  }

  Future<void> _writeBalanceAdjustmentsSheet(
    Excel workbook,
    DateTime start,
    DateTime end,
  ) async {
    final accountNames = await _loadAccountNames();
    final adjustments = (await _accountRepository.getAllAdjustments()).where(
      (a) => !a.adjustedAt.isBefore(start) && a.adjustedAt.isBefore(end),
    );

    final sheet = workbook['余额'];
    sheet.appendRow([
      TextCellValue('账户ID'),
      TextCellValue('账户'),
      TextCellValue('币种'),
      TextCellValue('调整时间'),
      TextCellValue('调整前余额'),
      TextCellValue('调整后余额'),
      TextCellValue('增减金额'),
      TextCellValue('操作人'),
      TextCellValue('备注'),
    ]);
    for (final adjustment in adjustments) {
      sheet.appendRow([
        TextCellValue(adjustment.accountId),
        TextCellValue(
          accountNames[adjustment.accountId] ?? adjustment.accountId,
        ),
        TextCellValue(adjustment.currencyCode),
        TextCellValue(_formatDateTime(adjustment.adjustedAt)),
        DoubleCellValue(adjustment.previousBalance),
        DoubleCellValue(adjustment.newBalance),
        DoubleCellValue(adjustment.deltaAmount),
        TextCellValue(adjustment.operatorLabel),
        TextCellValue(adjustment.note ?? ''),
      ]);
    }
  }

  Future<Map<String, String>> _loadCategoryNames() async {
    final categories = await _categoryRepository.getAll();
    return {for (final category in categories) category.id: category.name};
  }

  Future<Map<String, String>> _loadAccountNames() async {
    final accounts = await _accountRepository.getAll();
    return {for (final account in accounts) account.id: account.name};
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatDateTime(DateTime d) =>
      '${_formatDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
