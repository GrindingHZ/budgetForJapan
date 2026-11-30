import 'dart:async';

import '../../../../core/config/constants.dart';
import '../../../../core/utils/clock.dart';
import '../entities/sync_models.dart';
import '../rules/sync_rules.dart';
import 'sync_engine.dart';

/// When sync runs (TR-SYN-04): debounced 3 s after a save, right away on app
/// start, resume, network back and an FCM `{type: "sync"}`; retries with the
/// TR-SYN-02 backoff after network/5xx errors. The 15-minute background run is
/// workmanager's (data/services/background_sync.dart); while the app is open a
/// timer does the same.
class SyncScheduler {
  SyncScheduler({
    required Future<SyncReport> Function() run,
    required Clock clock,
    this.debounce = AppConstants.syncDebounce,
    this.periodic = AppConstants.syncPeriodic,
  }) : _run = run,
       _clock = clock;

  final Future<SyncReport> Function() _run;
  final Clock _clock;
  final Duration debounce;
  final Duration periodic;

  final _states = StreamController<SyncRunState>.broadcast();
  SyncRunState _state = const SyncRunState();

  bool _started = false;
  int _failures = 0;
  Timer? _debounce;
  Timer? _retry;
  Timer? _periodic;
  SyncReport? lastReport;

  bool get isStarted => _started;
  SyncRunState get state => _state;
  Stream<SyncRunState> get states => _states.stream;

  /// Signed in with consent: sync may run. Runs once now.
  void start() {
    if (_started) return;
    _started = true;
    _periodic = Timer.periodic(periodic, (_) {
      // While waiting to retry, the backoff decides (TR-SYN-02).
      if (_state.phase != SyncPhase.waitingToRetry &&
          _state.phase != SyncPhase.running) {
        unawaited(requestNow());
      }
    });
    requestNow();
  }

  /// Signed out: no more runs.
  void stop() {
    _started = false;
    _debounce?.cancel();
    _retry?.cancel();
    _periodic?.cancel();
    _failures = 0;
    _set(const SyncRunState());
  }

  /// After a save or edit (debounced).
  void requestSoon() {
    if (!_started) return;
    _debounce?.cancel();
    _debounce = Timer(debounce, () => unawaited(_go()));
  }

  /// Start, resume, network back, push message, "Sync now".
  Future<SyncReport?> requestNow() {
    if (!_started) return Future.value(null);
    _debounce?.cancel();
    return _go();
  }

  Future<SyncReport?> _go() async {
    if (!_started) return null;
    _retry?.cancel();
    _set(
      SyncRunState(
        phase: SyncPhase.running,
        lastErrorCode: _state.lastErrorCode,
      ),
    );
    SyncReport report;
    try {
      report = await _run();
    } catch (e) {
      report = const SyncReport(SyncOutcome.failed);
    }
    lastReport = report;
    if (!_started) return report;
    switch (report.outcome) {
      case SyncOutcome.ok:
        _failures = 0;
        _set(const SyncRunState());
      case SyncOutcome.retryLater:
        _failures++;
        final wait = SyncRules.backoffFor(_failures);
        _retry = Timer(wait, () => unawaited(_go()));
        _set(
          SyncRunState(
            phase: SyncPhase.waitingToRetry,
            lastErrorCode: report.errorCode,
            nextRetryAt: _clock.now().add(wait),
          ),
        );
      case SyncOutcome.blocked:
        _set(
          SyncRunState(
            phase: SyncPhase.blocked,
            lastErrorCode: report.errorCode,
          ),
        );
      case SyncOutcome.failed:
        _set(
          SyncRunState(
            phase: SyncPhase.failed,
            lastErrorCode: report.errorCode,
          ),
        );
    }
    return report;
  }

  /// The failed runs in a row (for tests and the status screen).
  int get failures => _failures;

  void _set(SyncRunState s) {
    _state = s;
    if (!_states.isClosed) _states.add(s);
  }

  void dispose() {
    stop();
    _states.close();
  }
}
