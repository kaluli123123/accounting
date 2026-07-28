/// 家庭成员角色。首版只区分可管理家庭的所有者与普通协作成员。
enum HouseholdRole { owner, member }

/// 家庭空间的云端领域模型。
class Household {
  const Household({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String ownerUid;
  final DateTime createdAt;
}

/// 家庭成员及其角色；角色是 Rules 与客户端操作权限的共同依据。
class HouseholdMember {
  const HouseholdMember({
    required this.uid,
    required this.role,
    required this.joinedAt,
    this.displayName,
  });

  final String uid;
  final HouseholdRole role;
  final DateTime joinedAt;
  final String? displayName;
}

/// 一次性家庭邀请。邀请文档 ID 同时作为不可猜测的邀请码。
class HouseholdInvite {
  const HouseholdInvite({
    required this.id,
    required this.householdId,
    required this.createdBy,
    required this.createdAt,
    required this.expiresAt,
    this.usedAt,
    this.usedBy,
    this.revokedAt,
  });

  final String id;
  final String householdId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? usedAt;
  final String? usedBy;
  final DateTime? revokedAt;

  bool get isUsed => usedAt != null;
  bool get isRevoked => revokedAt != null;
  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now);
}

/// 家庭页需要的原子快照：空间、当前成员列表和当前用户角色来自同一 scope。
class HouseholdSnapshot {
  const HouseholdSnapshot({
    required this.household,
    required this.members,
    required this.currentUserRole,
  });

  final Household household;
  final List<HouseholdMember> members;
  final HouseholdRole currentUserRole;

  bool get canManageMembers => currentUserRole == HouseholdRole.owner;
}

/// 家庭协作错误分类；presentation 层据此映射 ARB 文案，不展示 SDK 原始错误。
enum HouseholdFailureReason {
  unavailable,
  cloudIdentityRequired,
  invalidInvite,
  expiredInvite,
  usedInvite,
  revokedInvite,
  permissionDenied,
  alreadyInHousehold,
  notFound,
}

class HouseholdException implements Exception {
  const HouseholdException(this.reason);

  final HouseholdFailureReason reason;
}
