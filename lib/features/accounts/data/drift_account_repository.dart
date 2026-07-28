import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../sync/domain/sync_models.dart';
import '../../sync/domain/sync_repository.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/balance_adjustment.dart';

/// `AccountRepository` 的 drift 实现。首次启动(表为空)时按
/// `entry_sheet.dart` 现有硬编码的三个账户名种子数据，初始余额为 0
/// (首页的 ¥8,420 是未接数据前的纯 UI 占位，没有权威来源可以拆分到
/// 每个账户，真实余额从 0 开始靠记账/手动调整累积)。
class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db, this._sync);

  final AppDatabase _db;
  final SyncMutationRecorder _sync;

  Future<void> _ensureSeeded() async {
    final existing = await (_db.select(
      _db.accounts,
    )..limit(1)).getSingleOrNull();
    if (existing != null) return;

    await _db.transaction(() async {
      for (final seed in _seedAccounts) {
        final createdAt = DateTime.now();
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
                createdAt: createdAt,
              ),
            );
        await _enqueueAccount(
          AccountRow(
            id: seed.id,
            name: seed.name,
            kind: seed.kind.name,
            currencyCode: 'CNY',
            balance: 0,
            ownerType: AccountOwnerType.individual.name,
            createdAt: createdAt,
          ),
        );
      }
    });
  }

  @override
  Future<List<Account>> getAll() async {
    await _ensureSeeded();
    final rows = await (_db.select(
      _db.accounts,
    )..where((table) => table.archivedAt.isNull())).get();
    return rows.map(_toDomain).toList();
  }

  @override
  Stream<List<Account>> watchAll() async* {
    await _ensureSeeded();
    yield* (_db.select(_db.accounts)
          ..where((table) => table.archivedAt.isNull()))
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
    String? ownerUid,
  }) async {
    final createdAt = DateTime.now();
    final id = 'acc_${createdAt.microsecondsSinceEpoch}';
    final row = AccountRow(
      id: id,
      name: name,
      kind: kind.name,
      currencyCode: currencyCode,
      balance: initialBalance,
      ownerType: ownerType.name,
      ownerUid: ownerUid,
      createdAt: createdAt,
    );
    await _db.transaction(() async {
      await _db.into(_db.accounts).insert(row);
      await _enqueueAccount(row);
    });
    return Account(
      id: id,
      name: name,
      kind: kind,
      currencyCode: currencyCode,
      balance: initialBalance,
      ownerType: ownerType,
      ownerUid: ownerUid,
    );
  }

  /// 更新账户级归属；已有交易无需改写，会在读取共同账本时继承最新归属。
  @override
  Future<void> setOwnerType(
    String accountId,
    AccountOwnerType ownerType, {
    String? ownerUid,
  }) async {
    await _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.accounts,
          )..where((table) => table.id.equals(accountId))).write(
            AccountsCompanion(
              ownerType: Value(ownerType.name),
              ownerUid: Value(ownerUid),
            ),
          );
      if (updated == 0) {
        throw StateError('Account does not exist: $accountId');
      }
      // 归属切换会改变账户、历史流水、附件和余额审计的远端 scope。
      // 全量重同步既上传新 scope，也为旧 scope 补 tombstone，避免隐私残留。
      await _sync.enqueueMutation(
        entityType: SyncEntityType.fullLedger,
        entityId: 'ledger',
        operation: SyncOperation.fullResync,
        scopeType: SyncScopeType.local,
      );
    });
  }

  @override
  Future<void> archiveAccount(String accountId) async {
    await _db.transaction(() async {
      final archivedAt = DateTime.now();
      final updated =
          await (_db.update(_db.accounts)..where(
                (table) =>
                    table.id.equals(accountId) & table.archivedAt.isNull(),
              ))
              .write(AccountsCompanion(archivedAt: Value(archivedAt)));
      if (updated == 0) {
        throw StateError('Active account does not exist: $accountId');
      }
      final row = await (_db.select(
        _db.accounts,
      )..where((table) => table.id.equals(accountId))).getSingle();
      await _enqueueAccount(row);
    });
  }

  @override
  Future<BalanceAdjustment> adjustBalance({
    required String accountId,
    required double newBalance,
    required String operatorLabel,
    String? operatorUid,
    String? note,
  }) async {
    if (!newBalance.isFinite) {
      throw ArgumentError.value(
        newBalance,
        'newBalance',
        'must be a finite value',
      );
    }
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
              currencyCode: Value(row.currencyCode),
              operatorLabel: operatorLabel,
              operatorUid: Value(operatorUid),
              note: Value(note),
              adjustedAt: adjustedAt,
            ),
          );
      final updatedAccount = row.copyWith(balance: newBalance);
      await _enqueueAccount(updatedAccount);
      await _sync.enqueueMutation(
        entityType: SyncEntityType.balanceAdjustment,
        entityId: id,
        operation: SyncOperation.upsert,
        scopeType: SyncScopeType.local,
        payload: {
          'id': id,
          'accountId': accountId,
          'previousBalance': previousBalance,
          'newBalance': newBalance,
          'deltaAmount': delta,
          'currencyCode': row.currencyCode,
          'operatorLabel': operatorLabel,
          'operatorUid': operatorUid,
          'note': note,
          'adjustedAt': adjustedAt.toUtc().toIso8601String(),
        },
      );

      return BalanceAdjustment(
        id: id,
        accountId: accountId,
        previousBalance: previousBalance,
        newBalance: newBalance,
        deltaAmount: delta,
        currencyCode: row.currencyCode,
        operatorLabel: operatorLabel,
        operatorUid: operatorUid,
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
            currencyCode: row.currencyCode,
            operatorLabel: row.operatorLabel,
            operatorUid: row.operatorUid,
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
    archivedAt: row.archivedAt,
  );

  Future<void> _enqueueAccount(AccountRow row) {
    return _sync.enqueueMutation(
      entityType: SyncEntityType.account,
      entityId: row.id,
      operation: SyncOperation.upsert,
      scopeType: SyncScopeType.local,
      payload: {
        'id': row.id,
        'name': row.name,
        'kind': row.kind,
        'currencyCode': row.currencyCode,
        'balance': row.balance,
        'ownerType': row.ownerType,
        'ownerUid': row.ownerUid,
        'archivedAt': row.archivedAt?.toUtc().toIso8601String(),
        'createdAt': row.createdAt.toUtc().toIso8601String(),
      },
    );
  }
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
