/// Pure sync rules (spec 12.6). No I/O.
abstract final class SyncRules {
  /// TR-SYN-02: network or 5xx errors retry after 30 s, 1, 2, 4, 8, then
  /// every 15 min (cap). [failures] counts the failed runs in a row (1 = first).
  static const backoff = <Duration>[
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 4),
    Duration(minutes: 8),
    Duration(minutes: 15),
  ];

  static Duration backoffFor(int failures) {
    if (failures <= 0) return Duration.zero;
    final i = failures - 1;
    return i < backoff.length ? backoff[i] : backoff.last;
  }

  /// TR-SYN-03: a pulled record is not written when the local copy is dirty
  /// with a later updatedAt (its push will win or come back stale). An equal
  /// updatedAt is kept too: the server breaks that tie by deviceId
  /// (TR-SYN-10), so the push decides.
  static bool keepLocal({
    required bool localExists,
    required bool localDirty,
    required int localUpdatedAtMs,
    required int serverUpdatedAtMs,
  }) => localExists && localDirty && localUpdatedAtMs >= serverUpdatedAtMs;

  /// TR-SYN-02 applied: the row becomes synced only if it was not changed
  /// again since it was sent (same outbox seq and same updatedAt).
  static bool markSyncedAfterApplied({
    required int sentSeq,
    required int? currentSeq,
  }) => currentSeq == sentSeq;
}
