import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/categories/domain/category_repository.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/import_export/csv_transfer_service.dart';
import '../../../core/import_export/structured_backup_exporter.dart';
import '../../accounts/domain/account_repository.dart';
import '../../sync/domain/sync_repository.dart';
import '../../transactions/domain/transaction_repository.dart';

part 'csv_transfer_providers.g.dart';

/// 组合 CSV 服务所需的仓库接口，presentation 层不直接依赖 get_it。
@riverpod
CsvTransferService csvTransferService(Ref ref) {
  return CsvTransferService(
    getIt<TransactionRepository>(),
    getIt<CategoryRepository>(),
    getIt<AccountRepository>(),
  );
}

/// 完整结构化备份服务，直接共享组合根中的同一数据库连接。
@riverpod
StructuredBackupService structuredBackupService(Ref ref) {
  return StructuredBackupService(
    getIt<AppDatabase>(),
    getIt<SyncMutationRecorder>(),
  );
}
