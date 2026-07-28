part of 'local_sync_store.dart';

/// Firestore 文档 ID 只由稳定实体类型和本地 ID 组成，revision 不参与，
/// 因此同一实体的并发更新会落到同一个事务检查点。
String syncDocumentId(SyncEntityType entityType, String entityId) {
  return '${entityType.name}__$entityId';
}

final class _LocalSyncEntity {
  const _LocalSyncEntity(this.entityType, this.entityId, this.payload);

  final SyncEntityType entityType;
  final String entityId;
  final Map<String, Object?> payload;
}

Map<String, Object?>? _decodePayload(String? payloadJson) {
  if (payloadJson == null) return null;
  final decoded = jsonDecode(payloadJson);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Sync payload must be an object');
  }
  return decoded;
}

Map<String, Object?> _accountPayload(AccountRow row) => {
  'id': row.id,
  'name': row.name,
  'kind': row.kind,
  'currencyCode': row.currencyCode,
  'balance': row.balance,
  'ownerType': row.ownerType,
  'ownerUid': row.ownerUid,
  'archivedAt': row.archivedAt?.toUtc().toIso8601String(),
  'createdAt': row.createdAt.toUtc().toIso8601String(),
};

Map<String, Object?> _categoryPayload(CategoryRow row) => {
  'id': row.id,
  'name': row.name,
  'sortOrder': row.sortOrder,
};

Map<String, Object?> _subcategoryPayload(SubcategoryRow row) => {
  'id': row.id,
  'categoryId': row.categoryId,
  'name': row.name,
  'sortOrder': row.sortOrder,
};

Map<String, Object?> _transactionPayload(TransactionRow row) => {
  'id': row.id,
  'type': row.type,
  'status': row.status,
  'amount': row.amount,
  'currencyCode': row.currencyCode,
  'categoryId': row.categoryId,
  'accountId': row.accountId,
  'fromAccountId': row.fromAccountId,
  'toAccountId': row.toAccountId,
  'merchant': row.merchant,
  'note': row.note,
  'occurredAt': row.occurredAt.toUtc().toIso8601String(),
  'importBatchId': row.importBatchId,
  'createdAt': row.createdAt.toUtc().toIso8601String(),
};

Map<String, Object?> _attachmentPayload(TransactionAttachmentRow row) => {
  'id': row.id,
  'transactionId': row.transactionId,
  'fileName': row.fileName,
  'mimeType': row.mimeType,
  'ocrCandidateJson': row.ocrCandidateJson,
  'byteLength': row.bytes.length,
  'createdAt': row.createdAt.toUtc().toIso8601String(),
};

Map<String, Object?> _budgetPayload(BudgetRow row) => {
  'id': row.id,
  'categoryId': row.categoryId,
  'amountLimit': row.amountLimit,
  'currencyCode': row.currencyCode,
  'createdAt': row.createdAt.toUtc().toIso8601String(),
};

Map<String, Object?> _adjustmentPayload(BalanceAdjustmentRow row) => {
  'id': row.id,
  'accountId': row.accountId,
  'previousBalance': row.previousBalance,
  'newBalance': row.newBalance,
  'deltaAmount': row.deltaAmount,
  'currencyCode': row.currencyCode,
  'operatorLabel': row.operatorLabel,
  'operatorUid': row.operatorUid,
  'note': row.note,
  'adjustedAt': row.adjustedAt.toUtc().toIso8601String(),
};

Map<String, Object?> _templatePayload(TransactionTemplateRow row) => {
  'id': row.id,
  'name': row.name,
  'transactionType': row.transactionType,
  'amount': row.amount,
  'currencyCode': row.currencyCode,
  'categoryId': row.categoryId,
  'accountId': row.accountId,
  'fromAccountId': row.fromAccountId,
  'toAccountId': row.toAccountId,
  'merchant': row.merchant,
  'note': row.note,
  'isActive': row.isActive,
  'createdAt': row.createdAt.toUtc().toIso8601String(),
  'updatedAt': row.updatedAt.toUtc().toIso8601String(),
};

Map<String, Object?> _rulePayload(CashFlowRuleRow row) => {
  'id': row.id,
  'name': row.name,
  'transactionType': row.transactionType,
  'amount': row.amount,
  'currencyCode': row.currencyCode,
  'accountId': row.accountId,
  'categoryId': row.categoryId,
  'merchant': row.merchant,
  'note': row.note,
  'frequency': row.frequency,
  'startDate': row.startDate.toUtc().toIso8601String(),
  'isActive': row.isActive,
  'createdAt': row.createdAt.toUtc().toIso8601String(),
  'updatedAt': row.updatedAt.toUtc().toIso8601String(),
};

String _requiredString(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('$key must be a non-empty string');
  }
  return value;
}

String? _optionalString(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('$key must be a string or null');
  }
  return value;
}

double _requiredNumber(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is! num || !value.isFinite) {
    throw FormatException('$key must be a finite number');
  }
  return value.toDouble();
}

int _requiredInt(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is! int) {
    throw FormatException('$key must be an integer');
  }
  return value;
}

bool _requiredBool(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is! bool) {
    throw FormatException('$key must be a boolean');
  }
  return value;
}

DateTime _requiredDate(Map<String, Object?> payload, String key) {
  final value = _requiredString(payload, key);
  final date = DateTime.tryParse(value);
  if (date == null) {
    throw FormatException('$key must be an ISO-8601 date');
  }
  return date;
}

DateTime? _optionalDate(Map<String, Object?> payload, String key) {
  final value = _optionalString(payload, key);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) {
    throw FormatException('$key must be an ISO-8601 date or null');
  }
  return date;
}
