import 'household.dart';

/// 家庭空间的领域仓库契约。Firebase 具体类型只存在于 data 层。
abstract interface class HouseholdRepository {
  /// 监听当前用户唯一激活的家庭空间；未加入家庭时推送 `null`。
  Stream<HouseholdSnapshot?> watchActiveHousehold(String uid);

  /// 创建家庭并在同一批写入中把创建者登记为 owner。
  Future<Household> createHousehold({
    required String uid,
    required String name,
    String? displayName,
  });

  /// 仅 owner 可创建高熵、一次性且有过期时间的邀请。
  Future<HouseholdInvite> createInvite({
    required String householdId,
    required String actorUid,
    Duration validity = const Duration(days: 7),
  });

  /// 仅 owner 可撤销尚未使用的邀请。
  Future<void> revokeInvite({
    required String householdId,
    required String inviteId,
    required String actorUid,
  });

  /// 在一个 Firestore transaction 中消费邀请、写成员并激活家庭。
  Future<Household> acceptInvite({
    required String inviteCode,
    required String uid,
    String? displayName,
  });
}
