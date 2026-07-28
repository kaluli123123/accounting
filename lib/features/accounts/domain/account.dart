/// 账户的类型。目前只覆盖 `entry_sheet.dart` 已有的三种硬编码账户
/// (现金/信用卡/银行卡)，`loan`/`investment` 等属于 P1/P2，本期不实现。
enum AccountKind { cash, checking, creditCard }

/// 账户的归属：`individual`(私有，只有自己可见) 或 `shared`(家庭共同)。
/// 对应 CLAUDE.md"家庭空间用账户级归属隔离"的硬性规则；本地先支持归属
/// 标记和共同账本筛选，成员身份与远端同步在 Firebase 配置后接入。
enum AccountOwnerType { individual, shared }

/// 账户领域实体。`balance` 是当前余额缓存值，记账(增/减)和手动余额调整
/// (见 `BalanceAdjustment`)都会更新它；金额统一用 `double`(元)，
/// 不引入 minor-unit 整数化。
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.currencyCode,
    required this.balance,
    required this.ownerType,
    this.ownerUid,
    this.archivedAt,
  });

  final String id;
  final String name;
  final AccountKind kind;
  final String currencyCode;
  final double balance;
  final AccountOwnerType ownerType;
  final String? ownerUid;
  final DateTime? archivedAt;
}
