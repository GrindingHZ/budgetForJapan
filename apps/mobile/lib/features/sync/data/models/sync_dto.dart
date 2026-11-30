import '../../domain/entities/sync_models.dart';
import '../mappers/sync_mappers.dart';

/// Wire models of the sync and devices routes. Names are those of the
/// contract schemas (SyncPushDto, SyncChangeDto, SyncPushResponseDto,
/// SyncResultDto, SyncRecordDto, SyncErrorDto, SyncPullResponseDto,
/// PutDeviceDto), checked by test/core/network/contract_test.dart.
abstract final class SyncDto {
  static const pushSchema = 'SyncPushDto';
  static const changeSchema = 'SyncChangeDto';
  static const pushResponseSchema = 'SyncPushResponseDto';
  static const resultSchema = 'SyncResultDto';
  static const recordSchema = 'SyncRecordDto';
  static const errorSchema = 'SyncErrorDto';
  static const pullResponseSchema = 'SyncPullResponseDto';
  static const putDeviceSchema = 'PutDeviceDto';

  static const changeFields = ['entity', 'op', 'id', 'updatedAt', 'data'];
  static const resultFields = [
    'id',
    'entity',
    'status',
    'serverVersion',
    'record',
    'error',
  ];
  static const recordFields = [
    'entity',
    'id',
    'updatedAt',
    'deletedAt',
    'version',
    'changeSeq',
    'data',
  ];
  static const errorFields = ['code', 'message', 'details'];
  static const pullFields = ['changes', 'nextCursor', 'hasMore', 'fullResync'];

  /// POST /v1/sync/push body. The changes are the outbox payloads as stored.
  static Map<String, Object?> pushBody(
    String deviceId,
    List<OutboxEntry> changes,
  ) => {
    'deviceId': deviceId,
    'changes': [for (final c in changes) _change(c.payload)],
  };

  /// Only the SyncChangeDto fields; `data` is left out of deletes.
  static Map<String, Object?> _change(Map<String, Object?> p) => {
    'entity': p['entity'],
    'op': p['op'],
    'id': p['id'],
    'updatedAt': p['updatedAt'],
    if (p['op'] != 'delete' && p['data'] != null) 'data': p['data'],
  };

  static SyncRecord record(Map<String, Object?> j) => SyncRecord(
    entity: j['entity']! as String,
    id: j['id']! as String,
    updatedAtMs: SyncMappers.ms(j['updatedAt']! as String),
    deletedAtMs: SyncMappers.msOrNull(j['deletedAt']),
    data: (j['data'] as Map?)?.cast<String, Object?>() ?? const {},
    changeSeq: j['changeSeq']?.toString(),
  );

  static PushResult result(Map<String, Object?> j) {
    final status = PushStatus.values.firstWhere(
      (s) => s.name == j['status'],
      orElse: () => PushStatus.rejected,
    );
    final record = j['record'];
    final error = j['error'];
    return PushResult(
      id: j['id']! as String,
      entity: j['entity']! as String,
      status: status,
      record: record is Map ? SyncDto.record(record.cast()) : null,
      errorCode: error is Map
          ? error['code'] as String?
          : (status == PushStatus.rejected ? 'UNKNOWN' : null),
      errorMessage: error is Map ? error['message'] as String? : null,
    );
  }

  static List<PushResult> pushResponse(Map<String, Object?> j) => [
    for (final r in (j['results'] as List? ?? const []).cast<Map>())
      result(r.cast()),
  ];

  static PullPage pullResponse(Map<String, Object?> j) => PullPage(
    changes: [
      for (final c in (j['changes'] as List? ?? const []).cast<Map>())
        record(c.cast()),
    ],
    nextCursor: j['nextCursor']?.toString() ?? '0',
    hasMore: j['hasMore'] == true,
    fullResync: j['fullResync'] == true,
  );

  /// PUT /v1/devices/{deviceId} body.
  static Map<String, Object?> putDevice({
    required String? fcmToken,
    required String appVersion,
  }) => {'fcmToken': fcmToken, 'appVersion': appVersion};
}
