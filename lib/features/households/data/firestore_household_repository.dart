import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firebase/firebase_runtime.dart';
import '../domain/household.dart';
import '../domain/household_repository.dart';

/// Firestore 家庭协作实现。家庭数据只存在于云端；Firebase 不可用时本地账本
/// 继续工作，本仓库返回明确的不可用错误。
class FirestoreHouseholdRepository implements HouseholdRepository {
  FirestoreHouseholdRepository({FirebaseFirestore? firestore})
    : _injectedFirestore = firestore;

  final FirebaseFirestore? _injectedFirestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  @override
  Stream<HouseholdSnapshot?> watchActiveHousehold(String uid) {
    if (!FirebaseRuntime.isAvailable) {
      return Stream<HouseholdSnapshot?>.error(
        const HouseholdException(HouseholdFailureReason.unavailable),
      );
    }
    if (uid.isEmpty) {
      return Stream<HouseholdSnapshot?>.error(
        const HouseholdException(HouseholdFailureReason.cloudIdentityRequired),
      );
    }

    late final StreamController<HouseholdSnapshot?> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
    userSubscription;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
    householdSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
    membersSubscription;
    DocumentSnapshot<Map<String, dynamic>>? householdDocument;
    QuerySnapshot<Map<String, dynamic>>? membersSnapshot;
    String? activeHouseholdId;

    void emitSnapshot() {
      if (controller.isClosed) return;
      final household = householdDocument;
      final members = membersSnapshot;
      if (household == null || members == null) return;
      if (!household.exists) {
        controller.addError(
          const HouseholdException(HouseholdFailureReason.notFound),
        );
        return;
      }
      final parsedMembers = members.docs.map(_memberFromDocument).toList()
        ..sort((left, right) {
          if (left.role != right.role) {
            return left.role == HouseholdRole.owner ? -1 : 1;
          }
          return left.joinedAt.compareTo(right.joinedAt);
        });
      final current = parsedMembers
          .where((member) => member.uid == uid)
          .firstOrNull;
      if (current == null) {
        controller.addError(
          const HouseholdException(HouseholdFailureReason.permissionDenied),
        );
        return;
      }
      controller.add(
        HouseholdSnapshot(
          household: _householdFromDocument(household),
          members: parsedMembers,
          currentUserRole: current.role,
        ),
      );
    }

    Future<void> switchHousehold(String? householdId) async {
      if (activeHouseholdId == householdId) return;
      activeHouseholdId = householdId;
      householdDocument = null;
      membersSnapshot = null;
      await householdSubscription?.cancel();
      await membersSubscription?.cancel();
      householdSubscription = null;
      membersSubscription = null;
      if (householdId == null || householdId.isEmpty) {
        if (!controller.isClosed) controller.add(null);
        return;
      }
      final householdReference = _firestore
          .collection('households')
          .doc(householdId);
      householdSubscription = householdReference.snapshots().listen((snapshot) {
        householdDocument = snapshot;
        emitSnapshot();
      }, onError: controller.addError);
      membersSubscription = householdReference
          .collection('members')
          .snapshots()
          .listen((snapshot) {
            membersSnapshot = snapshot;
            emitSnapshot();
          }, onError: controller.addError);
    }

    controller = StreamController<HouseholdSnapshot?>(
      onListen: () {
        userSubscription = _firestore
            .collection('householdMemberships')
            .doc(uid)
            .snapshots()
            .listen((snapshot) {
              final value = snapshot.data()?['householdId'];
              unawaited(switchHousehold(value is String ? value : null));
            }, onError: controller.addError);
      },
      onCancel: () async {
        await userSubscription?.cancel();
        await householdSubscription?.cancel();
        await membersSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  /// 创建家庭、owner 成员和用户 active household 的写入必须一起成功。
  @override
  Future<Household> createHousehold({
    required String uid,
    required String name,
    String? displayName,
  }) async {
    _requireCloudIdentity(uid);
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    final householdReference = _firestore.collection('households').doc();
    final membershipReference = _firestore
        .collection('householdMemberships')
        .doc(uid);
    final memberReference = householdReference.collection('members').doc(uid);
    final createdAt = DateTime.now().toUtc();
    try {
      await _firestore.runTransaction((transaction) async {
        final membership = await transaction.get(membershipReference);
        final active = membership.data()?['householdId'];
        if (active is String && active.isNotEmpty) {
          throw const HouseholdException(
            HouseholdFailureReason.alreadyInHousehold,
          );
        }
        transaction.set(householdReference, {
          'name': normalizedName,
          'ownerUid': uid,
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(memberReference, {
          'uid': uid,
          'role': HouseholdRole.owner.name,
          'displayName': _normalizedOptional(displayName),
          'joinedAt': Timestamp.fromDate(createdAt),
        });
        transaction.set(membershipReference, {
          'householdId': householdReference.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      return Household(
        id: householdReference.id,
        name: normalizedName,
        ownerUid: uid,
        createdAt: createdAt,
      );
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  /// 使用 256 bit 安全随机数生成不可枚举的邀请码；服务端规则仍负责 owner 校验。
  @override
  Future<HouseholdInvite> createInvite({
    required String householdId,
    required String actorUid,
    Duration validity = const Duration(days: 7),
  }) async {
    _requireCloudIdentity(actorUid);
    if (householdId.isEmpty || validity <= Duration.zero) {
      throw ArgumentError('householdId and validity must be valid');
    }
    final inviteId = _secureInviteCode();
    final inviteReference = _firestore
        .collection('householdInvites')
        .doc(inviteId);
    final memberReference = _firestore
        .collection('households')
        .doc(householdId)
        .collection('members')
        .doc(actorUid);
    final createdAt = DateTime.now().toUtc();
    final expiresAt = createdAt.add(validity);
    try {
      await _firestore.runTransaction((transaction) async {
        final actor = await transaction.get(memberReference);
        if (_roleFromDocument(actor) != HouseholdRole.owner) {
          throw const HouseholdException(
            HouseholdFailureReason.permissionDenied,
          );
        }
        transaction.set(inviteReference, {
          'householdId': householdId,
          'createdBy': actorUid,
          'createdAt': Timestamp.fromDate(createdAt),
          'expiresAt': Timestamp.fromDate(expiresAt),
          'usedAt': null,
          'usedBy': null,
          'revokedAt': null,
        });
      });
      return HouseholdInvite(
        id: inviteId,
        householdId: householdId,
        createdBy: actorUid,
        createdAt: createdAt,
        expiresAt: expiresAt,
      );
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  @override
  Future<void> revokeInvite({
    required String householdId,
    required String inviteId,
    required String actorUid,
  }) async {
    _requireCloudIdentity(actorUid);
    final inviteReference = _firestore
        .collection('householdInvites')
        .doc(inviteId);
    final actorReference = _firestore
        .collection('households')
        .doc(householdId)
        .collection('members')
        .doc(actorUid);
    try {
      await _firestore.runTransaction((transaction) async {
        final actor = await transaction.get(actorReference);
        if (_roleFromDocument(actor) != HouseholdRole.owner) {
          throw const HouseholdException(
            HouseholdFailureReason.permissionDenied,
          );
        }
        final invite = await transaction.get(inviteReference);
        final data = invite.data();
        if (!invite.exists || data?['householdId'] != householdId) {
          throw const HouseholdException(HouseholdFailureReason.invalidInvite);
        }
        if (data?['usedAt'] != null) {
          throw const HouseholdException(HouseholdFailureReason.usedInvite);
        }
        transaction.update(inviteReference, {
          'revokedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  /// 消费邀请的事务读取所有前置状态后才写入，防止邀请码被并发使用两次。
  @override
  Future<Household> acceptInvite({
    required String inviteCode,
    required String uid,
    String? displayName,
  }) async {
    _requireCloudIdentity(uid);
    final code = inviteCode.trim();
    if (code.isEmpty) {
      throw const HouseholdException(HouseholdFailureReason.invalidInvite);
    }
    final inviteReference = _firestore.collection('householdInvites').doc(code);
    final membershipReference = _firestore
        .collection('householdMemberships')
        .doc(uid);
    final now = DateTime.now().toUtc();
    try {
      return await _firestore.runTransaction<Household>((transaction) async {
        final invite = await transaction.get(inviteReference);
        final inviteData = invite.data();
        if (!invite.exists || inviteData == null) {
          throw const HouseholdException(HouseholdFailureReason.invalidInvite);
        }
        if (inviteData['revokedAt'] != null) {
          throw const HouseholdException(HouseholdFailureReason.revokedInvite);
        }
        if (inviteData['usedAt'] != null) {
          throw const HouseholdException(HouseholdFailureReason.usedInvite);
        }
        final expiresAt = _requiredTimestamp(inviteData, 'expiresAt').toDate();
        if (!expiresAt.isAfter(now)) {
          throw const HouseholdException(HouseholdFailureReason.expiredInvite);
        }
        final householdId = _requiredString(inviteData, 'householdId');
        final householdReference = _firestore
            .collection('households')
            .doc(householdId);
        final memberReference = householdReference
            .collection('members')
            .doc(uid);
        final household = await transaction.get(householdReference);
        if (!household.exists) {
          throw const HouseholdException(HouseholdFailureReason.notFound);
        }
        final membership = await transaction.get(membershipReference);
        final active = membership.data()?['householdId'];
        if (active is String && active.isNotEmpty && active != householdId) {
          throw const HouseholdException(
            HouseholdFailureReason.alreadyInHousehold,
          );
        }
        transaction.set(memberReference, {
          'uid': uid,
          'role': HouseholdRole.member.name,
          'displayName': _normalizedOptional(displayName),
          'joinedAt': Timestamp.fromDate(now),
          'inviteId': code,
        });
        transaction.set(membershipReference, {
          'householdId': householdId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(inviteReference, {
          'usedAt': FieldValue.serverTimestamp(),
          'usedBy': uid,
        });
        return _householdFromDocument(household);
      });
    } on FirebaseException catch (error) {
      throw _mapFirebaseError(error);
    }
  }

  void _requireCloudIdentity(String uid) {
    if (!FirebaseRuntime.isAvailable) {
      throw const HouseholdException(HouseholdFailureReason.unavailable);
    }
    if (uid.isEmpty) {
      throw const HouseholdException(
        HouseholdFailureReason.cloudIdentityRequired,
      );
    }
  }
}

Household _householdFromDocument(
  DocumentSnapshot<Map<String, dynamic>> document,
) {
  final data = document.data();
  if (!document.exists || data == null) {
    throw const HouseholdException(HouseholdFailureReason.notFound);
  }
  return Household(
    id: document.id,
    name: _requiredString(data, 'name'),
    ownerUid: _requiredString(data, 'ownerUid'),
    createdAt: _requiredTimestamp(data, 'createdAt').toDate(),
  );
}

HouseholdMember _memberFromDocument(
  QueryDocumentSnapshot<Map<String, dynamic>> document,
) {
  final data = document.data();
  return HouseholdMember(
    uid: document.id,
    role: HouseholdRole.values.byName(_requiredString(data, 'role')),
    displayName: data['displayName'] is String
        ? data['displayName'] as String
        : null,
    joinedAt: _requiredTimestamp(data, 'joinedAt').toDate(),
  );
}

HouseholdRole? _roleFromDocument(
  DocumentSnapshot<Map<String, dynamic>> document,
) {
  final role = document.data()?['role'];
  return role is String ? HouseholdRole.values.byName(role) : null;
}

String _secureInviteCode() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}

String? _normalizedOptional(String? value) {
  final normalized = value?.trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

String _requiredString(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('Household field $key must be a non-empty string');
  }
  return value;
}

Timestamp _requiredTimestamp(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! Timestamp) {
    throw FormatException('Household field $key must be a timestamp');
  }
  return value;
}

HouseholdException _mapFirebaseError(FirebaseException error) {
  if (error.code == 'permission-denied') {
    return const HouseholdException(HouseholdFailureReason.permissionDenied);
  }
  if (error.code == 'not-found') {
    return const HouseholdException(HouseholdFailureReason.notFound);
  }
  return const HouseholdException(HouseholdFailureReason.unavailable);
}
