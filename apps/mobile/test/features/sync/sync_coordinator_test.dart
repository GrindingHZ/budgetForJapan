import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/connectivity_watcher.dart';
import 'package:bolui/features/sync/data/services/platform_services.dart';
import 'package:bolui/features/sync/data/services/sync_coordinator.dart';
import 'package:bolui/features/sync/domain/usecases/sync_scheduler.dart';

import '../../support/fake_sync_server.dart';
import '../../support/sync_phone.dart';

class FakeBackground implements BackgroundSync {
  int scheduled = 0, cancelled = 0;

  @override
  Future<void> schedule() async => scheduled++;

  @override
  Future<void> cancel() async => cancelled++;
}

class FakePush implements PushMessaging {
  void Function()? onSync;
  void Function(String)? onToken;
  int stops = 0;

  @override
  Future<String?> start({
    required void Function() onSyncMessage,
    required void Function(String token) onTokenRefresh,
  }) async {
    onSync = onSyncMessage;
    onToken = onTokenRefresh;
    return 'fcm-1';
  }

  @override
  Future<void> stop() async => stops++;
}

void main() {
  late SyncPhone phone;
  late SyncScheduler scheduler;
  late FakeBackground background;
  late FakePush push;
  late StreamController<List<ConnectivityResult>> net;
  late StreamController<void> resumes;
  late SyncCoordinator coordinator;

  setUp(() {
    phone = SyncPhone(FakeSyncServer(), name: 'device-A');
    scheduler = SyncScheduler(
      run: phone.engine.run,
      clock: phone.clock,
      debounce: const Duration(milliseconds: 30),
    );
    background = FakeBackground();
    push = FakePush();
    net = StreamController.broadcast();
    resumes = StreamController.broadcast();
    coordinator = SyncCoordinator(
      scheduler: scheduler,
      api: phone.api,
      store: phone.store,
      appVersion: () async => '7',
      connectivity: ConnectivityWatcher(changes: net.stream),
      background: background,
      push: push,
      resumes: () => resumes.stream,
    );
  });
  tearDown(() async {
    scheduler.dispose();
    await net.close();
    await resumes.close();
    await phone.close();
  });

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test(
    'TR-PSH-10 / TR-SYN-04 sign-in registers the device and starts sync',
    () async {
      await coordinator.onSignedIn();
      await settle();
      expect(phone.api.putDevices, ['device-A-1']);
      expect(background.scheduled, 1);
      expect(phone.api.pulls, greaterThan(0));

      // A save → debounced push.
      final pushes = phone.api.pushes;
      await phone.savePayment('p1');
      await settle();
      expect(phone.api.pushes, pushes + 1);
      expect(await phone.outboxCount(), 0);

      // Network back, resume and an FCM {type: sync} each run a sync.
      final pulls = phone.api.pulls;
      net.add([ConnectivityResult.none]);
      net.add([ConnectivityResult.wifi]);
      await settle();
      resumes.add(null);
      await settle();
      push.onSync!();
      await settle();
      expect(phone.api.pulls, pulls + 3);

      // FCM token refresh registers again.
      push.onToken!('fcm-2');
      await settle();
      expect(phone.api.putDevices, hasLength(2));
    },
  );

  test('BR-ACC-07 sign out stops sync and removes the device', () async {
    await coordinator.onSignedIn();
    await settle();
    await coordinator.onSignedOut(removeDevice: true);
    expect(phone.api.deletedDevices, ['device-A-1']);
    expect(background.cancelled, 1);
    expect(push.stops, greaterThan(0));
    final pushes = phone.api.pushes;
    await phone.savePayment('p1');
    await settle();
    expect(phone.api.pushes, pushes);
    expect(await phone.outboxCount(), 1); // kept for the next sign-in
  });

  test('isSyncMessage reads the FCM data type', () {
    expect(isSyncMessage({'type': 'sync'}), isTrue);
    expect(isSyncMessage({'type': 'post', 'id': 'x'}), isFalse);
  });
}
