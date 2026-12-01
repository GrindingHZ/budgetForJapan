import 'dart:async';

import '../../../../core/network/connectivity_watcher.dart';
import '../../../auth/domain/repositories/session_repositories.dart';
import '../../domain/repositories/sync_repositories.dart';
import '../../domain/usecases/sync_scheduler.dart';
import 'platform_services.dart';

/// Starts and stops everything sync needs around a session (SessionHooks):
/// the scheduler and its triggers (TR-SYN-04), device registration
/// (TR-PSH-10) and the device removal on sign out (BR-ACC-07).
class SyncCoordinator implements SessionHooks {
  SyncCoordinator({
    required SyncScheduler scheduler,
    required SyncApi api,
    required SyncStore store,
    required Future<String> Function() appVersion,
    required ConnectivityWatcher connectivity,
    required BackgroundSync background,
    required PushMessaging push,
    Stream<void> Function()? resumes,
  }) : _scheduler = scheduler,
       _api = api,
       _store = store,
       _appVersion = appVersion,
       _connectivity = connectivity,
       _background = background,
       _push = push,
       _resumes = resumes;

  final SyncScheduler _scheduler;
  final SyncApi _api;
  final SyncStore _store;
  final Future<String> Function() _appVersion;
  final ConnectivityWatcher _connectivity;
  final BackgroundSync _background;
  final PushMessaging _push;
  final Stream<void> Function()? _resumes;

  final _subs = <StreamSubscription<void>>[];
  bool _active = false;
  String? _fcmToken;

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
    _fcmToken = await _push.start(
      onSyncMessage: () => unawaited(_scheduler.requestNow()),
      onTokenRefresh: (t) {
        _fcmToken = t;
        unawaited(registerDevice());
      },
    );
    await registerDevice();
  }

  /// TR-PSH-10: PUT /v1/devices/{deviceId} after sign-in and on token refresh.
  /// Errors are ignored: it runs again at the next sign-in or token.
  Future<bool> registerDevice() async {
    if (!_active) return false;
    try {
      await _api.putDevice(
        await _store.deviceId(),
        fcmToken: _fcmToken,
        appVersion: await _appVersion(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> onSignedOut({required bool removeDevice}) async {
    final wasActive = _active;
    _active = false;
    _scheduler.stop();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    _connectivity.stop();
    await _push.stop();
    await _background.cancel();
    if (removeDevice && wasActive) {
      try {
        await _api.deleteDevice(await _store.deviceId());
      } catch (_) {
        // Offline: the server forgets the device when its token stops working.
      }
    }
  }
}
