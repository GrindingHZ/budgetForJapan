import 'dart:async';

import '../../../../core/network/connectivity_watcher.dart';
import '../../../auth/domain/repositories/session_repositories.dart';
import '../../domain/repositories/sync_repositories.dart';
import '../../domain/usecases/sync_scheduler.dart';
import 'platform_services.dart';

/// Starts and stops everything sync needs around a session (SessionHooks):
/// the scheduler and its triggers (TR-SYN-04) and the background task.
class SyncCoordinator implements SessionHooks {
  SyncCoordinator({
    required SyncScheduler scheduler,
    required SyncStore store,
    required ConnectivityWatcher connectivity,
    required BackgroundSync background,
    Future<void> Function()? onLeave,
    Stream<void> Function()? resumes,
  }) : _scheduler = scheduler,
       _store = store,
       _connectivity = connectivity,
       _background = background,
       _onLeave = onLeave,
       _resumes = resumes;

  final SyncScheduler _scheduler;
  final SyncStore _store;
  final ConnectivityWatcher _connectivity;
  final BackgroundSync _background;
  final Future<void> Function()? _onLeave;
  final Stream<void> Function()? _resumes;

  final _subs = <StreamSubscription<void>>[];
  bool _active = false;

  bool get isActive => _active;

  @override
  Future<void> onSignedIn() async {
    if (_active) return;
    _active = true;
    _subs
      ..add(_store.outboxChanges().listen((_) => _scheduler.requestSoon()))
      ..addAll([
        if (_resumes != null)
          _resumes().listen((_) => unawaited(_scheduler.requestNow())),
      ]);
    _connectivity.start(() => unawaited(_scheduler.requestNow()));
    _scheduler.start();
    await _background.schedule();
  }

  @override
  Future<void> onSignedOut() async {
    await stop();
    await _onLeave?.call();
  }

  /// Stops sync without leaving the session (the container is disposed).
  Future<void> stop() async {
    _active = false;
    _scheduler.stop();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    _connectivity.stop();
    await _background.cancel();
  }
}
