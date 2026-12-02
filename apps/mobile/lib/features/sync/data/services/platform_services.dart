import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../../../core/config/constants.dart';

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
