import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/firebase/firebase_runtime.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/household.dart';
import '../domain/household_repository.dart';

part 'household_controller.g.dart';

/// 家庭空间的响应式编排层。没有 Firebase/云 UID 时返回 `null`，不会影响
/// 本地个人账本；所有成员权限与事务校验由 Repository 和 Rules 双重执行。
@Riverpod(keepAlive: true)
class HouseholdController extends _$HouseholdController {
  HouseholdRepository get _repository => getIt<HouseholdRepository>();

  @override
  Stream<HouseholdSnapshot?> build() {
    final auth = ref.watch(authControllerProvider);
    return auth.when(
      data: (session) {
        final uid = session?.uid;
        if (uid == null || !FirebaseRuntime.isAvailable) {
          return Stream<HouseholdSnapshot?>.value(null);
        }
        return _repository.watchActiveHousehold(uid);
      },
      loading: () => Stream<HouseholdSnapshot?>.value(null),
      error: (error, stackTrace) =>
          Stream<HouseholdSnapshot?>.error(error, stackTrace),
    );
  }

  /// 创建家庭并让当前云用户成为 owner。
  Future<Household> createHousehold(String name) async {
    final session = await _requireCloudSession();
    return _repository.createHousehold(
      uid: session.uid!,
      name: name,
      displayName: _displayName(session),
    );
  }

  /// 为当前家庭生成一次性邀请；普通成员会得到 permissionDenied。
  Future<HouseholdInvite> createInvite() async {
    final session = await _requireCloudSession();
    final snapshot = state.value;
    if (snapshot == null) {
      throw const HouseholdException(HouseholdFailureReason.notFound);
    }
    return _repository.createInvite(
      householdId: snapshot.household.id,
      actorUid: session.uid!,
    );
  }

  /// 撤销当前家庭的一条未使用邀请。
  Future<void> revokeInvite(String inviteId) async {
    final session = await _requireCloudSession();
    final snapshot = state.value;
    if (snapshot == null) {
      throw const HouseholdException(HouseholdFailureReason.notFound);
    }
    await _repository.revokeInvite(
      householdId: snapshot.household.id,
      inviteId: inviteId,
      actorUid: session.uid!,
    );
  }

  /// 使用邀请码加入家庭；消费邀请与成员写入由同一云端事务保证。
  Future<Household> acceptInvite(String inviteCode) async {
    final session = await _requireCloudSession();
    return _repository.acceptInvite(
      inviteCode: inviteCode,
      uid: session.uid!,
      displayName: _displayName(session),
    );
  }

  Future<AuthSession> _requireCloudSession() async {
    final session = await ref.read(authControllerProvider.future);
    if (session?.uid == null) {
      throw const HouseholdException(
        HouseholdFailureReason.cloudIdentityRequired,
      );
    }
    if (!FirebaseRuntime.isAvailable) {
      throw const HouseholdException(HouseholdFailureReason.unavailable);
    }
    return session!;
  }

  String? _displayName(AuthSession session) {
    final label = session.label.trim();
    return label.isEmpty ? null : label;
  }
}
