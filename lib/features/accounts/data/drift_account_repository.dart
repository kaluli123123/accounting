import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/balance_adjustment.dart';

/// `AccountRepository` 的 drift 实现。首次启动(表为空)时按
/// `entry_sheet.dart` 现有硬编码的三个账户名种子数据，初始余额为 0
/// (首页的 ¥8,420 是未接数据前的纯 UI 占位，没有权威来源可以拆分到
/// 每个账户，真实余额从 0 开始靠记账/手动调整累积)。
class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final AppDatabase _db;

  Future<void> _ensureSeeded() async {
    final existing = await (_db.select(
      _db.accounts,
    )..limit(1)).getSingleOrNull();
    if (existing != null) return;

    await _db.transaction(() async {
      for (final seed in _seedAccounts) {
        await _db
            .into(_db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: seed.id,
                name: seed.name,
                kind: seed.kind.name,
                currencyCode: 'CNY',
                balance: 0,
                ownerType: AccountOwnerType.individual.name,
                createdAt: DateTime.now(),
              ),
            );
      }
    });
  }

  @override
  Future<List<Account>> getAll() async {
    await _ensureSeeded();
    final rows = await _db.select(_db.accounts).get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Account>> watchAll() async* {
    await _ensureSeeded();
    yield* _db
        .select(_db.accounts)
        .watch()
        .map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<Account> createAccount({
    required String name,
    required AccountKind kind,
    required String currencyCode,
    required double initialBalance,
    required AccountOwnerType ownerType,
  }) async {
    final id = 'acc_${DateTime.now().microsecondsSinceEpoch}';
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: name,
            kind: kind.name,
            currencyCode: currencyCode,
            balance: initialBalance,
            ownerType: ownerType.name,
            createdAt: DateTime.now(),
          ),
        );
    return Account(
      id: id,
      name: name,
      kind: kind,
      currencyCode: currencyCode,
      balance: initialBalance,
      ownerType: ownerType,
    );
  }

  /// 更新账户级归属；已有交易无需改写，会在读取共同账本时继承最新归属。
  @override
  Future<void> setOwnerType(
    String accountId,
    AccountOwnerType ownerType,
  ) async {
    final updated =
        await (_db.update(_db.accounts)
              ..where((table) => table.id.equals(accountId)))
            .write(AccountsCompanion(ownerType: Value(ownerType.name)));
    if (updated == 0) {
      throw StateError('Account does not exist: $accountId');
    }
  }

  @override
  Future<void> applyBalanceDelta(String accountId, double delta) async {
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(accountId))).getSingle();
      await (_db.update(_db.accounts)..where((t) => t.id.equals(accountId)))
          .write(AccountsCompanion(balance: Value(row.balance + delta)));
    });
  }

  @override
  Future<BalanceAdjustment> adjustBalance({
    required String accountId,
    required double newBalance,
    required String operatorLabel,
    String? note,
  }) async {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(accountId))).getSingle();
      final previousBalance = row.balance;
      final delta = newBalance - previousBalance;

      await (_db.update(_db.accounts)..where((t) => t.id.equals(accountId)))
          .write(AccountsCompanion(balance: Value(newBalance)));

      final id = 'adj_${DateTime.now().microsecondsSinceEpoch}';
      final adjustedAt = DateTime.now();
      await _db
          .into(_db.balanceAdjustments)
          .insert(
            BalanceAdjustmentsCompanion.insert(
              id: id,
              accountId: accountId,
              previousBalance: previousBalance,
              newBalance: newBalance,
              deltaAmount: delta,
              operatorLabel: operatorLabel,
              note: Value(note),
              adjustedAt: adjustedAt,
            ),
          );

      return BalanceAdjustment(
        id: id,
        accountId: accountId,
        previousBalance: previousBalance,
        newBalance: newBalance,
        deltaAmount: delta,
        operatorLabel: operatorLabel,
        adjustedAt: adjustedAt,
        note: note,
      );
    });
  }

  @override
  Future<List<BalanceAdjustment>> getAllAdjustments() async {
    final rows = await (_db.select(
      _db.balanceAdjustments,
    )..orderBy([(t) => OrderingTerm.desc(t.adjustedAt)])).get();
    return rows
        .map(
          (row) => BalanceAdjustment(
            id: row.id,
            accountId: row.accountId,
            previousBalance: row.previousBalance,
            newBalance: row.newBalance,
            deltaAmount: row.deltaAmount,
            operatorLabel: row.operatorLabel,
            adjustedAt: row.adjustedAt,
            note: row.note,
          ),
        )
        .toList();
  }

  Account _toDomain(AccountRow row) => Account(
    id: row.id,
    name: row.name,
    kind: AccountKind.values.byName(row.kind),
    currencyCode: row.currencyCode,
    balance: row.balance,
    ownerType: AccountOwnerType.values.byName(row.ownerType),
    ownerUid: row.ownerUid,
  );
}

class _SeedAccount {
  const _SeedAccount({
    required this.id,
    required this.name,
    required this.kind,
  });
  final String id;
  final String name;
  final AccountKind kind;
}

/// 对齐 `entry_sheet.dart` 现有的 `_accounts = ['现金钱包', '信用卡', '银行卡账本']`。
const _seedAccounts = [
  _SeedAccount(id: 'acc_cash', name: '现金钱包', kind: AccountKind.cash),
  _SeedAccount(
    id: 'acc_credit_card',
    name: '信用卡',
    kind: AccountKind.creditCard,
  ),
  _SeedAccount(id: 'acc_checking', name: '银行卡账本', kind: AccountKind.checking),
];
