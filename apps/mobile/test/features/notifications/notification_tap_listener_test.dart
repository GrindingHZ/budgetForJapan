import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/notifications.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/notifications/data/services/notification_taps.dart';
import 'package:bolui/features/notifications/presentation/widgets/notification_tap_listener.dart';

import '../../support/harness.dart';
import 'notification_fakes.dart';

void main() {
  late List<String> opened;

  setUp(() => opened = []);

  Widget listener() => NotificationTapListener(
    onOpen: opened.add,
    child: const Scaffold(body: Text('home')),
  );

  appTest('a tapped notification opens its route', (tester, app) async {
    final taps = NotificationTaps();
    addTearDown(taps.dispose);
    await app.pump(
      tester,
      listener(),
      extra: [
        notificationTapsProvider.overrideWithValue(taps),
        onlineFeaturesEnabledProvider.overrideWithValue(false),
      ],
    );
    taps.open('/posts/p1');
    await tester.pump();
    expect(opened, ['/posts/p1']);
  });

  appTest('a tap that started the app opens after the first frame', (
    tester,
    app,
  ) async {
    final c = app.container(
      extra: [
        localNotifierProvider.overrideWithValue(
          FakeLocalNotifier(launch: '/me/insights/2026-10'),
        ),
        onlineFeaturesEnabledProvider.overrideWithValue(false),
      ],
    );
    await deliverLaunchTap(c);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(home: listener()),
      ),
    );
    await tester.pump();
    expect(opened, ['/me/insights/2026-10']);
  });

  appTest('no launch tap opens nothing', (tester, app) async {
    final c = app.container(
      extra: [
        localNotifierProvider.overrideWithValue(FakeLocalNotifier()),
        onlineFeaturesEnabledProvider.overrideWithValue(false),
      ],
    );
    await deliverLaunchTap(c);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(home: listener()),
      ),
    );
    await tester.pump();
    expect(opened, isEmpty);
  });

  appTest('online: asks for the notification permission once', (
    tester,
    app,
  ) async {
    Future<void> pump() => app.pump(
      tester,
      listener(),
      extra: [onlineFeaturesEnabledProvider.overrideWithValue(true)],
    );
    await pump();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await pump();
    await tester.pumpAndSettle();
    expect(
      app.device.calls.where((c) => c == 'requestNotificationPermission'),
      hasLength(1),
    );
  });

  appTest('signed out: no permission prompt', (tester, app) async {
    await app.pump(
      tester,
      listener(),
      extra: [onlineFeaturesEnabledProvider.overrideWithValue(false)],
    );
    await tester.pumpAndSettle();
    expect(app.device.calls, isNot(contains('requestNotificationPermission')));
  });
}
