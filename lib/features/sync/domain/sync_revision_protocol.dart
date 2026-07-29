import 'dart:convert';

import 'package:fixnum/fixnum.dart';

import 'sync_models.dart';

/// Firestore 事务读取远端 revision 后的唯一允许动作。
enum SyncRevisionAction { commit, alreadyApplied, rebase, conflict }

class SyncRevisionDecision {
  const SyncRevisionDecision({required this.action, required this.revision});

  final SyncRevisionAction action;
  final int revision;
}

/// 纯函数形式的 revision 前置检查。Firestore 事务可被 SDK 重试，调用此
/// 函数不会产生本地副作用；只有事务成功返回后才能确认 Drift outbox。
SyncRevisionDecision decideSyncRevision({
  required int baseRevision,
  required int remoteRevision,
  required String mutationId,
  required String mutationFingerprint,
  String? remoteMutationId,
  String? remoteMutationFingerprint,
}) {
  if (baseRevision < 0 || remoteRevision < 0) {
    throw ArgumentError('Revisions must be non-negative');
  }
  if (remoteMutationId == mutationId) {
    return SyncRevisionDecision(
      action: remoteMutationFingerprint == mutationFingerprint
          ? SyncRevisionAction.alreadyApplied
          : SyncRevisionAction.rebase,
      revision: remoteRevision,
    );
  }
  if (remoteRevision != baseRevision) {
    return SyncRevisionDecision(
      action: SyncRevisionAction.conflict,
      revision: remoteRevision,
    );
  }
  return SyncRevisionDecision(
    action: SyncRevisionAction.commit,
    revision: baseRevision + 1,
  );
}

/// 为 mutation 内容生成稳定的非加密指纹，用于区分"同一次提交重放"和
/// "网络等待期间同一 outbox 行又被本地编辑"。
String syncMutationFingerprint(
  SyncOperation operation,
  Map<String, Object?>? payload,
) {
  final source = '${operation.name}\n${jsonEncode(payload)}';
  var hash = Int64.parseHex('cbf29ce484222325');
  final prime = Int64.parseHex('100000001b3');
  for (final byte in utf8.encode(source)) {
    hash ^= Int64(byte);
    hash *= prime;
  }
  return hash.toRadixStringUnsigned(16).padLeft(16, '0');
}
