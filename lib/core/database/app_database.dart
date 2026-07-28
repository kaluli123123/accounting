import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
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

/// 预算表：按一级分类设置月度额度，每个分类最多一条(已花费不冗余存储，
/// 由 `TransactionsTable` 实时查询计算)。
@DataClassName('BudgetRow')
class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(CategoriesTable, #id)();
  RealColumn get amountLimit => real()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {categoryId},
  ];
}

/// 余额调整审计表：每次直接编辑账户余额都要落一条，满足 CLAUDE.md
/// "余额不是自由字段"的硬性规则。`operatorLabel` 取自 `AuthSession.label`
/// (展示用标签)，当前单用户本地场景不引入 uid 字段。
@DataClassName('BalanceAdjustmentRow')
class BalanceAdjustments extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  RealColumn get previousBalance => real()();
  RealColumn get newBalance => real()();
  RealColumn get deltaAmount => real()();
  TextColumn get operatorLabel => text()();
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

@DriftDatabase(
  tables: [
    Accounts,
    CategoriesTable,
    Subcategories,
    TransactionsTable,
    Budgets,
    BalanceAdjustments,
    TransactionTemplates,
    CashFlowRules,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(transactionTemplates);
        await migrator.createTable(cashFlowRules);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'accounting',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
