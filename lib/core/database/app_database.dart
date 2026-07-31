import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// 账户表：`ownerType` 控制个人/共同账户的账户级归属；`ownerUid` 在本地
/// 单用户阶段为空，待 Firebase 成员身份接入后保存具体归属成员。
/// `@DataClassName('AccountRow')`：drift 默认会把生成的行数据类命名成
/// `Account`，和 `features/accounts/domain/account.dart` 的领域实体同名冲突，
/// 加后缀区分"drift 原始行"和"领域实体"。
@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  TextColumn get currencyCode => text()();
  RealColumn get balance => real()();
  TextColumn get ownerType => text()();
  TextColumn get ownerUid => text().nullable()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 一级分类表，对应 `core/categories/domain/category.dart` 的 `Category`。
@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 二级分类表，对应 `Category.subcategories`。
@DataClassName('SubcategoryRow')
class Subcategories extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(CategoriesTable, #id)();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 交易流水表：支出/收入用 `accountId`，转账用 `fromAccountId`+`toAccountId`
/// (`accountId` 留空)；`categoryId` 只在支出/收入时有值。
@DataClassName('TransactionRow')
class TransactionsTable extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get status => text().withDefault(const Constant('settled'))();
  RealColumn get amount => real()();
  TextColumn get currencyCode => text()();
  TextColumn get categoryId =>
      text().nullable().references(CategoriesTable, #id)();
  TextColumn get accountId => text().nullable().references(Accounts, #id)();
  @ReferenceName('outgoingTransfers')
  TextColumn get fromAccountId => text().nullable().references(Accounts, #id)();
  @ReferenceName('incomingTransfers')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get importBatchId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 交易附件以二进制随本地数据库保存，和交易生命周期一致；OCR 只读取附件
/// 生成表单预填，不能绕过用户确认直接写入交易。
@DataClassName('TransactionAttachmentRow')
class TransactionAttachments extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId =>
      text().references(TransactionsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get fileName => text()();
  TextColumn get mimeType => text()();
  BlobColumn get bytes => blob()();
  TextColumn get ocrCandidateJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 预算表：按一级分类设置月度额度，每个分类最多一条(已花费不冗余存储，
/// 由 `TransactionsTable` 实时查询计算)。
@DataClassName('BudgetRow')
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(CategoriesTable, #id)();
  RealColumn get amountLimit => real()();
  TextColumn get currencyCode => text().withDefault(const Constant('CNY'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {categoryId},
  ];
}

/// 余额调整审计表：每次直接编辑账户余额都要落一条，满足 CLAUDE.md
/// "余额不是自由字段"的硬性规则。`operatorLabel` 用于本地化展示，
/// `operatorUid` 在 Firebase 身份可用时保存稳定操作者标识。
@DataClassName('BalanceAdjustmentRow')
class BalanceAdjustments extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  RealColumn get previousBalance => real()();
  RealColumn get newBalance => real()();
  RealColumn get deltaAmount => real()();
  TextColumn get currencyCode => text().withDefault(const Constant('CNY'))();
  TextColumn get operatorLabel => text()();
  TextColumn get operatorUid => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get adjustedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 记账模板只保存预填数据；使用模板时仍会打开记账表单由用户确认。
@DataClassName('TransactionTemplateRow')
class TransactionTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get transactionType => text()();
  RealColumn get amount => real()();
  TextColumn get currencyCode => text()();
  TextColumn get categoryId =>
      text().nullable().references(CategoriesTable, #id)();
  TextColumn get accountId => text().nullable().references(Accounts, #id)();
  @ReferenceName('templateOutgoingAccount')
  TextColumn get fromAccountId => text().nullable().references(Accounts, #id)();
  @ReferenceName('templateIncomingAccount')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 周期/单次现金流计划只生成预测事项，不自动写入正式交易。
@DataClassName('CashFlowRuleRow')
class CashFlowRules extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get transactionType => text()();
  RealColumn get amount => real()();
  TextColumn get currencyCode => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get categoryId => text().references(CategoriesTable, #id)();
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get frequency => text()();
  DateTimeColumn get startDate => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 每个业务实体最后确认的远端 revision；remote apply 与确认上传都在同一
/// Drift 事务内更新，避免同一远端变更重复影响余额。
@DataClassName('SyncMetadataRow')
class SyncMetadata extends Table {
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get scopeType => text()();
  TextColumn get scopeId => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  DateTimeColumn get remoteUpdatedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {entityType, entityId, scopeType};
}

/// 本地业务事务提交时同步追加的持久化 outbox；Firebase 不可用或离线时
/// 记录继续保留，后续身份升级/网络恢复后再重放。
@DataClassName('SyncOutboxRow')
class SyncOutbox extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get scopeType => text()();
  TextColumn get scopeId => text().nullable()();
  IntColumn get baseRevision => integer().withDefault(const Constant(0))();
  TextColumn get payloadJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// revision 不匹配时同时保存本地与远端 payload，必须由用户明确选择后
/// 才能生成下一次写入，禁止 last-write-wins 静默覆盖财务历史。
@DataClassName('SyncConflictRow')
class SyncConflicts extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get scopeType => text()();
  TextColumn get scopeId => text().nullable()();
  TextColumn get localOperation =>
      text().withDefault(const Constant('upsert'))();
  TextColumn get localPayloadJson => text().nullable()();
  TextColumn get remotePayloadJson => text().nullable()();
  IntColumn get localRevision => integer()();
  IntColumn get remoteRevision => integer()();
  DateTimeColumn get detectedAt => dateTime()();
  TextColumn get resolution => text().nullable()();
  DateTimeColumn get resolvedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Accounts,
    CategoriesTable,
    Subcategories,
    TransactionsTable,
    TransactionAttachments,
    Budgets,
    BalanceAdjustments,
    TransactionTemplates,
    CashFlowRules,
    SyncMetadata,
    SyncOutbox,
    SyncConflicts,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// 在 Web 上确保顶层事务提交后同步刷新 IndexedDB 后端。
  ///
  /// SHORTCUT: 当前锁定的 Drift/sqlite3 组合在 Chrome 的
  /// `sharedIndexedDb` 后端提交远程事务后没有触发 VFS flush，刷新页面会丢失
  /// 事务写入；事务外执行一个无副作用语句会让 Drift 刷新待写块。升级依赖后，
  /// 当"保存交易后立即刷新仍保留数据"的 E2E 通过且不需要此语句时删除覆盖。
  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) async {
    final result = await super.transaction(action, requireNew: requireNew);
    if (kIsWeb) {
      await customStatement('SELECT 1');
    }
    return result;
  }

  @override
  int get schemaVersion => 12;

  /// 只在列尚不存在时执行迁移，使中途失败后重试不会再次添加已落盘的列。
  ///
  /// Drift 会在全部迁移成功后才推进 `user_version`，但 SQLite DDL 可能已经写入；
  /// 逐列检查可让旧安装从这种部分迁移状态继续升级，而不是永久卡在启动阶段。
  Future<void> _addColumnIfMissing(
    Migrator migrator,
    TableInfo table,
    GeneratedColumn column,
  ) async {
    final tableName = table.actualTableName.replaceAll('"', '""');
    final existingColumns = await customSelect(
      'PRAGMA table_info("$tableName")',
    ).get();
    final alreadyExists = existingColumns.any(
      (row) => row.read<String>('name') == column.$name,
    );
    if (!alreadyExists) {
      await migrator.addColumn(table, column);
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(transactionTemplates);
        await migrator.createTable(cashFlowRules);
      }
      if (from < 3) {
        await _addColumnIfMissing(migrator, accounts, accounts.archivedAt);
      }
      if (from < 4) {
        await _addColumnIfMissing(migrator, budgets, budgets.currencyCode);
      }
      if (from < 5) {
        await _addColumnIfMissing(
          migrator,
          balanceAdjustments,
          balanceAdjustments.currencyCode,
        );
      }
      if (from < 6) {
        await migrator.createTable(transactionAttachments);
      }
      if (from < 7) {
        await _addColumnIfMissing(
          migrator,
          transactionsTable,
          transactionsTable.status,
        );
        await _addColumnIfMissing(
          migrator,
          transactionAttachments,
          transactionAttachments.ocrCandidateJson,
        );
      }
      if (from < 8) {
        await _addColumnIfMissing(
          migrator,
          balanceAdjustments,
          balanceAdjustments.operatorUid,
        );
      }
      if (from < 9) {
        await migrator.createTable(syncMetadata);
      }
      if (from < 10) {
        await migrator.createTable(syncOutbox);
      }
      if (from < 11) {
        await migrator.createTable(syncConflicts);
      } else if (from < 12) {
        await _addColumnIfMissing(
          migrator,
          syncConflicts,
          syncConflicts.localOperation,
        );
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'accounting',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.dart.js'),
      ),
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
