import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

part 'transaction_providers.g.dart';

/// 按日期范围筛选的交易流水，`family` 参数是 `(start, end)`，首页/报表切换
/// 周/月/年/自定义时传入不同的范围即可拿到对应的响应式列表。
@riverpod
Stream<List<Transaction>> transactionsByDateRange(Ref ref, DateTime start, DateTime end) {
  return getIt<TransactionRepository>().watchByDateRange(start, end);
}
