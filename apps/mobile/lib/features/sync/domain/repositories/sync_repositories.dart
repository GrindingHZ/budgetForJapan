import '../entities/sync_models.dart';

/// The sync routes (POST /v1/sync/push, GET /v1/sync/pull, devices). Throws
/// `Failure`s (ApiFailure with the code, NetworkFailure without a response).
abstract interface class SyncApi {
  Future<List<PushResult>> push(String deviceId, List<OutboxEntry> changes);

  /// [since] null pulls from the start.
  Future<PullPage> pull({String? since, required int limit});

  /// TR-PSH-10: PUT /v1/devices/{deviceId}.
  Future<void> putDevice(
    String deviceId, {
    String? fcmToken,
    required String appVersion,
  });

  /// BR-ACC-07: DELETE /v1/devices/{deviceId} on sign out.
  Future<void> deleteDevice(String deviceId);
}

/// The local side of sync: outbox, synced tables and sync_state.
abstract interface class SyncStore {
  /// Up to [limit] outbox rows without a rejection, oldest first (TR-SYN-02).
  Future<List<OutboxEntry>> pushable(int limit);

  /// Applies the results of one push (each in a transaction).
  Future<void> applyPushResults(
    List<OutboxEntry> sent,
    List<PushResult> results,
  );

  /// TR-SYN-03: applies one pulled change in a transaction.
  Future<void> applyPulled(SyncRecord record);

  /// TR-SYN-06: after a full re-pull, synced local rows the server did not
  /// send are gone on the server: they are marked deleted.
  Future<void> reconcileAfterFullPull(Map<String, Set<String>> seen);

  Future<String?> cursor();
  Future<void> setCursor(String? cursor);

  /// The phone's device id (made once, kept in sync_state).
  Future<String> deviceId();

  Future<void> markPushed(DateTime at);
  Future<void> markPulled(DateTime at);
  Future<void> markSuccess(DateTime at);

  Stream<SyncStatus> watchStatus();
  Future<SyncStatus> status();
  Stream<List<SyncIssue>> watchIssues();

  /// Sync issues: send a rejected change again.
  Future<void> retryIssue(int seq);

  /// Sync issues: drop a rejected change; the phone keeps its copy.
  Future<void> discardIssue(int seq);

  /// Fires after every outbox change (the debounced trigger, TR-SYN-04).
  Stream<void> outboxChanges();
}

/// The local data an account change touches (BR-ACC-06/07).
abstract interface class LocalAccountData {
  /// Payments, custom categories, settings or outbox rows on the phone.
  Future<bool> hasData();

  /// "Remove": deletes the synced data and starts from the defaults.
  /// Waiting payments and the notification log stay (they are never synced).
  Future<void> removeAll();

  /// "Keep and merge" into another account: every local record is queued
  /// again for push with its own updatedAt (merge by last write, TR-SYN-05).
  /// Payments get new ids, because payment ids are global on the server and
  /// the old ones belong to the other account (ID_CONFLICT otherwise).
  Future<void> prepareMergeIntoNewAccount();
}
