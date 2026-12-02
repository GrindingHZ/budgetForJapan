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

void main() {
  late SyncPhone phone;
  late SyncScheduler scheduler;
  late FakeBackground background;
  var leaves = 0;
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
    leaves = 0;
    net = StreamController.broadcast();
    resumes = StreamController.broadcast();
    coordinator = SyncCoordinator(
      scheduler: scheduler,
      store: phone.store,
      connectivity: ConnectivityWatcher(changes: net.stream),
      background: background,
      onLeave: () async => leaves++,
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

  test('TR-SYN-04 sign-in starts sync', () async {
    await coordinator.onSignedIn();
    await settle();
    expect(background.scheduled, 1);
    expect(phone.api.pulls, greaterThan(0));

    // A save → debounced push.
    final pushes = phone.api.pushes;
    await phone.savePayment('p1');
    await settle();
    expect(phone.api.pushes, pushes + 1);
    expect(await phone.outboxCount(), 0);

    // Network back and resume each run a sync.
    final pulls = phone.api.pulls;
    net.add([ConnectivityResult.none]);
    net.add([ConnectivityResult.wifi]);
    await settle();
    resumes.add(null);
    await settle();
    expect(phone.api.pulls, pulls + 2);
  });

  test(
    'BR-ACC-07 sign out stops sync and forgets the notification cursor',
    () async {
      await coordinator.onSignedIn();
      await settle();
      await coordinator.onSignedOut();
      expect(background.cancelled, 1);
      expect(leaves, 1);
      final pushes = phone.api.pushes;
      await phone.savePayment('p1');
      await settle();
      expect(phone.api.pushes, pushes);
      expect(await phone.outboxCount(), 1); // kept for the next sign-in
    },
  );
}
