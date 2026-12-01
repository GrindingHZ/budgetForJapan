// Sync wire concepts in plain Dart (spec 12.6, 13.6). The `data` maps are
// the entity `*SyncDataDto` fields as JSON.

/// One outbox row ready to push. [payload] is the push change
/// `{entity, op, id, updatedAt, data}` the OutboxWriter stored.
class OutboxEntry {
  const OutboxEntry({
    required this.seq,
    required this.entity,
    required this.entityId,
    required this.op,
    required this.payload,
    required this.updatedAtMs,
  });

  final int seq;
  final String entity;
  final String entityId;
  final String op;
  final Map<String, Object?> payload;

  /// The change's updatedAt (ms), to tell whether the row changed again.
  final int updatedAtMs;
}

/// A stored server record (SyncRecordDto).
class SyncRecord {
  const SyncRecord({
    required this.entity,
    required this.id,
    required this.updatedAtMs,
    required this.deletedAtMs,
    required this.data,
    this.changeSeq,
  });

  final String entity;
  final String id;
  final int updatedAtMs;

  /// A tombstone (TR-SYN-06).
  final int? deletedAtMs;
  final Map<String, Object?> data;
  final String? changeSeq;

  bool get isTombstone => deletedAtMs != null;
}

enum PushStatus { applied, stale, rejected }

/// One result of POST /v1/sync/push, in the order of the changes.
class PushResult {
  const PushResult({
    required this.id,
    required this.entity,
    required this.status,
    this.record,
    this.errorCode,
    this.errorMessage,
  });

  final String id;
  final String entity;
  final PushStatus status;

  /// stale only: the stored server record.
  final SyncRecord? record;

  /// rejected only (ErrorCode of the contract).
  final String? errorCode;
  final String? errorMessage;
}

/// One page of GET /v1/sync/pull.
class PullPage {
  const PullPage({
    required this.changes,
    required this.nextCursor,
    required this.hasMore,
    required this.fullResync,
  });

  final List<SyncRecord> changes;

  /// Opaque: stored as a string (contract README).
  final String nextCursor;
  final bool hasMore;
  final bool fullResync;
}

/// A rejected change shown in Settings → Sync issues (TR-SYN-02).
class SyncIssue {
  const SyncIssue({
    required this.seq,
    required this.entity,
    required this.entityId,
    required this.op,
    required this.errorCode,
    required this.errorMessage,
    required this.enqueuedAtMs,
    required this.attempts,
  });

  final int seq;
  final String entity;
  final String entityId;
  final String op;
  final String errorCode;
  final String errorMessage;
  final int enqueuedAtMs;
  final int attempts;
}

/// What Settings → Sync status shows.
class SyncStatus {
  const SyncStatus({
    required this.pending,
    required this.issues,
    this.lastPushAt,
    this.lastPullAt,
    this.lastSuccessAt,
  });

  static const empty = SyncStatus(pending: 0, issues: 0);

  /// Outbox rows waiting to be pushed (without rejected ones).
  final int pending;

  /// Rejected rows (Sync issues).
  final int issues;
  final DateTime? lastPushAt;
  final DateTime? lastPullAt;
  final DateTime? lastSuccessAt;
}

/// The engine's state for the screens.
enum SyncPhase { idle, running, waitingToRetry, failed, blocked }

class SyncRunState {
  const SyncRunState({
    this.phase = SyncPhase.idle,
    this.lastErrorCode,
    this.nextRetryAt,
  });

  final SyncPhase phase;

  /// For example NETWORK, UPGRADE_REQUIRED, CONSENT_REQUIRED.
  final String? lastErrorCode;
  final DateTime? nextRetryAt;
}
