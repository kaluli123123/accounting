/// 当前登录会话的展示层模型，独立于 Firebase 的 `User` 类型：
/// `User` 的构造函数不公开，无法用来表示 demo 测试账号这种非 Firebase
/// 的会话，所以登录状态统一收敛成这个轻量模型，Settings 等界面只认它。
class AuthSession {
  const AuthSession({
    required this.label,
    this.uid,
    this.email,
    this.isAnonymous = false,
    this.isDemo = false,
    this.hasPendingCloudMigration = false,
  });

  /// 用于展示的身份标签，例如邮箱地址、"匿名用户"。
  final String label;
  final String? uid;
  final String? email;
  final bool isAnonymous;
  final bool isDemo;
  final bool hasPendingCloudMigration;

  bool get isCloudBacked => uid != null;
}
