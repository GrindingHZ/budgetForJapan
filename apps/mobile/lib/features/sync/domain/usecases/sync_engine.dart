import 'dart:async';

import '../../../../core/config/constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/clock.dart';
import '../repositories/sync_repositories.dart';

/// How one run ended.
enum SyncOutcome {
  ok,

  /// No network, a timeout or a 5xx/429: try again with backoff (TR-SYN-02).
  retryLater,

  /// 426 UPGRADE_REQUIRED, 401 or 403 (consent): no retry until something
  /// changes (an update, a new sign-in, consent).
  blocked,

  /// Anything else (a 400 of the whole push, a bug).
  failed,
}

class SyncReport {
  const SyncReport(
    this.outcome, {
    this.failure,
    this.pushed = 0,
    this.pulled = 0,
  });

  final SyncOutcome outcome;
  final Failure? failure;
  final int pushed;
  final int pulled;

  /// A short code for the screens: NETWORK or the API error code.
  String? get errorCode => switch (failure) {
    null => null,
    ApiFailure(:final code) => code,
    NetworkFailure() => 'NETWORK',
    _ => 'UNEXPECTED',
  };
}

/// The sync engine (spec 12.6, TR-SYN-01..06). One [run] pushes the outbox
/// and pulls the server changes; the scheduler decides when to run.
class SyncEngine {
  SyncEngine({
    required SyncApi api,
    required SyncStore store,
    required Clock clock,
    this.pushBatch = AppConstants.syncPushBatch,
    this.pullPage = AppConstants.syncPullPage,
  }) : _api = api,
       _store = store,
       _clock = clock;

  final SyncApi _api;
  final SyncStore _store;
  final Clock _clock;
  final int pushBatch;
  final int pullPage;

  Future<SyncReport>? _running;
  bool _again = false;

  /// Runs once. A call while a run is going makes one more run after it
  /// (the second call gets that run's report).
  Future<SyncReport> run() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  /// Runs [body] with no sync run alongside it: waits for a run that is
  /// going, and holds back the runs asked for meanwhile until [body] ends;
  /// then one run follows (their callers get its report). Developer options
  /// → Delete all data runs in here, so a push cannot bring back what it
  /// deletes.
  Future<T> exclusive<T>(Future<T> Function() body) async {
    for (var running = _running; running != null; running = _running) {
      await running;
    }
    final hold = Completer<SyncReport>();
    _running = hold.future;
    _again = false;
    try {
      return await body();
    } finally {
      _running = null;
      final again = _again;
      _again = false;
      hold.complete(again ? run() : const SyncReport(SyncOutcome.ok));
    }
  }

  Future<SyncReport> _loop() async {
    SyncReport report;
    do {
      _again = false;
      report = await _runOnce();
    } while (_again && report.outcome == SyncOutcome.ok);
    return report;
  }

  Future<SyncReport> _runOnce() async {
    var pushed = 0;
    var pulled = 0;
    try {
      final deviceId = await _store.deviceId();
      // TR-SYN-05: a phone that never pulled (first sign-in, or after a
      // "Remove"/"Keep and merge") pulls everything first, then pushes.
      if (await _store.cursor() == null) pulled += await _pullAll();
      pushed = await _pushAll(deviceId);
      pulled += await _pullAll();
      await _store.markSuccess(_clock.now());
      return SyncReport(SyncOutcome.ok, pushed: pushed, pulled: pulled);
    } on Failure catch (f) {
      return SyncReport(
        _classify(f),
        failure: f,
        pushed: pushed,
        pulled: pulled,
      );
    } catch (e) {
      return SyncReport(
        SyncOutcome.failed,
        failure: UnexpectedFailure(e.runtimeType.toString()),
        pushed: pushed,
        pulled: pulled,
      );
    }
  }

  static SyncOutcome _classify(Failure f) => switch (f) {
    NetworkFailure() => SyncOutcome.retryLater,
    ApiFailure(:final statusCode) when statusCode >= 500 || statusCode == 429 =>
      SyncOutcome.retryLater,
    ApiFailure(:final statusCode)
        when statusCode == 426 || statusCode == 401 || statusCode == 403 =>
      SyncOutcome.blocked,
    AuthFailure() => SyncOutcome.blocked,
    _ => SyncOutcome.failed,
  };

  /// TR-SYN-02: batches of up to 200 outbox rows, oldest first.
  Future<int> _pushAll(String deviceId) async {
    var total = 0;
    for (var guard = 0; guard < 1000; guard++) {
      final batch = await _store.pushable(pushBatch);
      if (batch.isEmpty) break;
      final results = await _api.push(deviceId, batch);
      await _store.applyPushResults(batch, results);
      await _store.markPushed(_clock.now());
      total += batch.length;
      if (batch.length < pushBatch) break;
    }
    return total;
  }

  /// TR-SYN-03: pages of 500 until hasMore is false; the cursor is saved
  /// after each page. TR-SYN-06: fullResync drops the cursor and pulls again
  /// from the start, then reconciles the local synced rows.
  Future<int> _pullAll() async {
    var since = await _store.cursor();
    Map<String, Set<String>>? seen;
    var total = 0;
    for (var guard = 0; guard < 100000; guard++) {
      final page = await _api.pull(since: since, limit: pullPage);
      if (page.fullResync) {
        if (seen != null) {
          throw const UnexpectedFailure('fullResync during a full re-pull');
        }
        seen = {};
        since = null;
        await _store.setCursor(null);
        continue;
      }
      for (final c in page.changes) {
        await _store.applyPulled(c);
        seen?.putIfAbsent(c.entity, () => {}).add(c.id);
      }
      total += page.changes.length;
      since = page.nextCursor;
      await _store.setCursor(since);
      if (!page.hasMore) break;
    }
    if (seen != null) await _store.reconcileAfterFullPull(seen);
    await _store.markPulled(_clock.now());
    return total;
  }
}
