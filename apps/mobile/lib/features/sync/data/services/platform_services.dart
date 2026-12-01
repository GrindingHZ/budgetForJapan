import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/push/push_inbox.dart';

/// TR-SYN-04: the 15-minute background sync (workmanager, network constraint).
abstract interface class BackgroundSync {
  Future<void> schedule();
  Future<void> cancel();
}

class NoBackgroundSync implements BackgroundSync {
  const NoBackgroundSync();

  @override
  Future<void> schedule() async {}

  @override
  Future<void> cancel() async {}
}

/// The workmanager task names.
abstract final class BackgroundTasks {
  static const periodicSync = 'bolui.periodicSync';
}

class WorkmanagerBackgroundSync implements BackgroundSync {
  WorkmanagerBackgroundSync(this._dispatcher);

  /// The top-level `@pragma('vm:entry-point')` callback dispatcher.
  final Function _dispatcher;
  bool _initialized = false;

  @override
  Future<void> schedule() async {
    try {
      if (!_initialized) {
        await Workmanager().initialize(_dispatcher);
        _initialized = true;
      }
      await Workmanager().registerPeriodicTask(
        BackgroundTasks.periodicSync,
        BackgroundTasks.periodicSync,
        frequency: AppConstants.syncPeriodic,
        // The app syncs in the foreground at sign-in; a second engine right
        // away doubles memory on small phones, so the first run waits a period.
        initialDelay: AppConstants.syncPeriodic,
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (_) {
      // No workmanager (tests, unsupported platform): foreground sync only.
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await Workmanager().cancelByUniqueName(BackgroundTasks.periodicSync);
    } catch (_) {}
  }
}

/// FCM (TR-PSH-10, TR-SYN-04 `{type: "sync"}`). Optional: no Firebase
/// project exists yet, so the build enables it only with FCM_ENABLED=true
/// (and a google-services.json); otherwise it is skipped silently.
abstract interface class PushMessaging {
  /// Starts push. Returns the FCM token, or null when push is off.
  Future<String?> start({
    required void Function() onSyncMessage,
    required void Function(String token) onTokenRefresh,
  });

  Future<void> stop();
}

class NoPushMessaging implements PushMessaging {
  const NoPushMessaging();

  @override
  Future<String?> start({
    required void Function() onSyncMessage,
    required void Function(String token) onTokenRefresh,
  }) async => null;

  @override
  Future<void> stop() async {}
}

/// Is this data message a sync trigger?
bool isSyncMessage(Map<String, dynamic> data) => data['type'] == 'sync';

class FcmPushMessaging implements PushMessaging {
  FcmPushMessaging({this.backgroundHandler, this.inbox});

  /// Top-level handler for messages while the app is in the background.
  final Future<void> Function(RemoteMessage)? backgroundHandler;

  /// TR-PSH-10: other messages in front and taps go to the UI
  /// (features/notifications PushListener).
  final PushInbox? inbox;
  final _subs = <StreamSubscription<Object?>>[];

  /// The tap that started the app is handled once per process.
  static bool _initialHandled = false;

  static PushMessage _toPush(RemoteMessage m) => PushMessage(
    Map<String, Object?>.of(m.data),
    title: m.notification?.title,
    body: m.notification?.body,
  );

  @override
  Future<String?> start({
    required void Function() onSyncMessage,
    required void Function(String token) onTokenRefresh,
  }) async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final m = FirebaseMessaging.instance;
      final bg = backgroundHandler;
      if (bg != null) FirebaseMessaging.onBackgroundMessage(bg);
      await stop();
      _subs
        ..add(
          FirebaseMessaging.onMessage.listen((msg) {
            if (isSyncMessage(msg.data)) {
              onSyncMessage();
            } else {
              inbox?.addForeground(_toPush(msg));
            }
          }),
        )
        ..add(
          FirebaseMessaging.onMessageOpenedApp.listen(
            (msg) => inbox?.addOpened(_toPush(msg)),
          ),
        )
        // The server sends to FCM registration tokens (13.10), so the token
        // API is used, not the newer installation-id registration.
        // ignore: deprecated_member_use
        ..add(m.onTokenRefresh.listen(onTokenRefresh));
      if (!_initialHandled && inbox != null) {
        _initialHandled = true;
        final initial = await m.getInitialMessage();
        if (initial != null) inbox!.addOpened(_toPush(initial));
      }
      // ignore: deprecated_member_use
      return await m.getToken();
    } catch (e) {
      debugPrint('Push off: ${e.runtimeType}');
      return null;
    }
  }

  @override
  Future<void> stop() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }
}

/// App resumes (TR-SYN-04 "on app start and resume").
Stream<void> appResumes() {
  late final StreamController<void> c;
  AppLifecycleListener? l;
  c = StreamController<void>.broadcast(
    onListen: () => l = AppLifecycleListener(onResume: () => c.add(null)),
    onCancel: () {
      l?.dispose();
      l = null;
    },
  );
  return c.stream;
}
