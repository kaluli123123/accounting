import 'package:get_it/get_it.dart';

import '../../features/accounts/data/drift_account_repository.dart';
import '../../features/accounts/domain/account_repository.dart';
import '../../features/auth/data/firebase_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/budgets/data/drift_budget_repository.dart';
import '../../features/budgets/domain/budget_repository.dart';
import '../../features/households/data/firestore_household_repository.dart';
import '../../features/households/domain/household_repository.dart';
import '../../features/planning/data/drift_planning_repository.dart';
import '../../features/planning/domain/planning_repository.dart';
import '../../features/sync/data/firestore_sync_repository.dart';
import '../../features/sync/data/local_sync_store.dart';
import '../../features/sync/domain/sync_repository.dart';
import '../../features/transactions/data/drift_transaction_repository.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../categories/data/drift_category_repository.dart';
import '../categories/domain/category_repository.dart';
import '../database/app_database.dart';

/// get_it 组合根：唯一允许把 `data/` 层具体实现 `new` 出来的地方。
/// `application/` 层的 Riverpod Notifier 只通过 `getIt<XxxRepository>()`
/// 拿接口，不知道也不关心背后具体是哪个实现（见 CLAUDE.md/AGENTS.md
/// "架构分层"一节）。`setupServiceLocator()` 在 main.dart 启动时调用一次。
final getIt = GetIt.instance;

void setupServiceLocator() {
  // 全局唯一的本地数据库连接，所有仓库共享同一个实例，保证跨表写入
  // (比如记账同时改交易+账户余额+预算)能落在同一个 db 事务里。
  getIt.registerLazySingleton<AppDatabase>(() => AppDatabase());
  getIt.registerLazySingleton<LocalSyncStore>(
    () => LocalSyncStore(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<SyncMutationRecorder>(
    () => getIt<LocalSyncStore>(),
  );
  getIt.registerLazySingleton<SyncRepository>(
    () => FirestoreSyncRepository(getIt<LocalSyncStore>()),
  );
  getIt.registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository());
  getIt.registerLazySingleton<HouseholdRepository>(
    () => FirestoreHouseholdRepository(),
  );
  getIt.registerLazySingleton<CategoryRepository>(
    () => DriftCategoryRepository(
      getIt<AppDatabase>(),
      getIt<SyncMutationRecorder>(),
    ),
  );
  getIt.registerLazySingleton<AccountRepository>(
    () => DriftAccountRepository(
      getIt<AppDatabase>(),
      getIt<SyncMutationRecorder>(),
    ),
  );
  getIt.registerLazySingleton<TransactionRepository>(
    () => DriftTransactionRepository(
      getIt<AppDatabase>(),
      getIt<SyncMutationRecorder>(),
    ),
  );
  getIt.registerLazySingleton<BudgetRepository>(
    () => DriftBudgetRepository(
      getIt<AppDatabase>(),
      getIt<SyncMutationRecorder>(),
    ),
  );
  getIt.registerLazySingleton<PlanningRepository>(
    () => DriftPlanningRepository(
      getIt<AppDatabase>(),
      getIt<SyncMutationRecorder>(),
    ),
  );
}
