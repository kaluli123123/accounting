import 'dart:typed_data';

/// 可同步业务实体类型；名字会持久化到 Drift 与 Firestore，不可随意改名。
enum SyncEntityType {
  account,
  category,
  subcategory,
  transaction,
  attachment,
  budget,
  balanceAdjustment,
  transactionTemplate,
  cashFlowRule,
  fullLedger,
}

/// outbox 中的操作语义；删除使用 tombstone，完整恢复使用 fullResync。
enum SyncOperation { upsert, delete, fullResync }

/// 数据可见范围；local 会在 Firebase 身份建立后认领为 user 或 household。
enum SyncScopeType { local, user, household }

enum SyncConflictResolution { keepLocal, useRemote }

enum SyncStatus {
  unavailable,
  localOnly,
  offline,
  queued,
  idle,
  syncing,
  conflict,
  error,
}

/// 附件同步所需的本地不可变内容；Firestore 只保存元数据和 Storage 指针。
class SyncAttachmentData {
  const SyncAttachmentData({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

class SyncOutboxItem {
  const SyncOutboxItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.scopeType,
    required this.baseRevision,
    required this.createdAt,
    required this.attemptCount,
    this.scopeId,
    this.payloadJson,
    this.lastError,
    this.nextAttemptAt,
  });

  final String id;
  final SyncEntityType entityType;
  final String entityId;
  final SyncOperation operation;
  final SyncScopeType scopeType;
  final String? scopeId;
  final int baseRevision;
  final String? payloadJson;
  final DateTime createdAt;
  final int attemptCount;
  final String? lastError;
  final DateTime? nextAttemptAt;
}

class SyncConflict {
  const SyncConflict({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.scopeType,
    required this.localOperation,
    required this.localRevision,
    required this.remoteRevision,
    required this.detectedAt,
    this.scopeId,
    this.localPayloadJson,
    this.remotePayloadJson,
    this.resolution,
    this.resolvedAt,
  });

  final String id;
  final SyncEntityType entityType;
  final String entityId;
  final SyncScopeType scopeType;
  final String? scopeId;
  final SyncOperation localOperation;
  final String? localPayloadJson;
  final String? remotePayloadJson;
  final int localRevision;
  final int remoteRevision;
  final DateTime detectedAt;
  final SyncConflictResolution? resolution;
  final DateTime? resolvedAt;
}

class SyncSummary {
  const SyncSummary({
    required this.status,
    required this.pendingCount,
    required this.conflictCount,
    this.lastSyncedAt,
    this.lastError,
  });

  final SyncStatus status;
  final int pendingCount;
  final int conflictCount;
  final DateTime? lastSyncedAt;
  final String? lastError;
}
