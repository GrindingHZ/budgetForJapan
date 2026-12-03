import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/platform/device_control.dart';
import 'package:bolui/core/platform/listener_control.dart';
import 'package:bolui/features/capture/presentation/notification_log/notification_log_controller.dart';
import 'package:bolui/features/capture/presentation/payment_apps/payment_apps_controller.dart';

import '../../../support/fake_platform.dart';
import '../../../support/harness.dart';

class _SlowDevice extends FakeDeviceControl {
  final gate = Completer<void>();

  @override
  Future<List<InstalledApp>> installedApps() async {
    await gate.future;
    return super.installedApps();
  }
}

class _SlowListener extends FakeListenerControl {
  final gate = Completer<void>();

  @override
  Future<List<LoggedNotification>> recentNotifications() async {
    await gate.future;
    return super.recentNotifications();
  }
}

ProviderContainer _container(
  TestApp app, {
  DeviceControl? device,
  ListenerControl? listener,
}) {
  final c = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(app.db),
      clockProvider.overrideWithValue(app.clock),
      prefsProvider.overrideWithValue(app.prefs),
      captureHostProvider.overrideWithValue(app.host),
      listenerControlProvider.overrideWithValue(listener ?? app.listener),
      deviceControlProvider.overrideWithValue(device ?? app.device),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('Payment apps closed while the apps load: no error', () async {
    final app = TestApp();
    addTearDown(app.close);
    final device = _SlowDevice();
    final c = _container(app, device: device);
    final sub = c.listen(paymentAppsControllerProvider, (_, _) {});
    await pumpEventQueue();
    sub.close();
    await pumpEventQueue();
    expect(c.exists(paymentAppsControllerProvider), isFalse);
    device.gate.complete();
    await pumpEventQueue();
  });

  test('Notification log closed during a read: no error', () async {
    final app = TestApp();
    addTearDown(app.close);
    final listener = _SlowListener();
    final c = _container(app, listener: listener);
    final sub = c.listen(notificationLogControllerProvider, (_, _) {});
    await pumpEventQueue();
    sub.close();
    await pumpEventQueue();
    expect(c.exists(notificationLogControllerProvider), isFalse);
    listener.gate.complete();
    await pumpEventQueue();
  });
}
