/// 余额手动调整的审计记录。CLAUDE.md 硬性规则：余额可以直接编辑，但每次
/// 编辑必须落一条带日期/操作人/增减金额的审计记录，不能只改一个数字不留痕。
class BalanceAdjustment {
  const BalanceAdjustment({
    required this.id,
    required this.accountId,
    required this.previousBalance,
    required this.newBalance,
    required this.deltaAmount,
    required this.operatorLabel,
    required this.adjustedAt,
    this.note,
  });

  final String id;
  final String accountId;
  final double previousBalance;
  final double newBalance;
  final double deltaAmount;

  /// 操作人展示标签，取自 `AuthSession.label`(如"匿名用户"/邮箱)。当前是
  /// 单用户本地场景，不引入独立的 Firebase uid 字段。
  final String operatorLabel;
  final DateTime adjustedAt;
  final String? note;
}
