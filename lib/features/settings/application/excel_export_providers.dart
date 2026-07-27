import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/categories/domain/category_repository.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/import_export/excel_exporter.dart';
import '../../accounts/domain/account_repository.dart';
import '../../budgets/domain/budget_repository.dart';
import '../../transactions/domain/transaction_repository.dart';

part 'excel_export_providers.g.dart';

/// `ExcelExporter` 无内部状态，只是把 4 个仓库接口组合成一个导出服务，
/// 这里按架构规则从 getIt 解析具体实现，presentation 层不直接碰 getIt。
@riverpod
ExcelExporter excelExporter(Ref ref) {
  return ExcelExporter(
    transactionRepository: getIt<TransactionRepository>(),
    budgetRepository: getIt<BudgetRepository>(),
    accountRepository: getIt<AccountRepository>(),
    categoryRepository: getIt<CategoryRepository>(),
  );
}
