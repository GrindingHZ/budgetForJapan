import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/notifications/data/models/notification_settings_dto.dart';
import 'package:bolui/features/notifications/domain/entities/notification_settings.dart';
import 'package:bolui/features/notifications/presentation/providers/notification_settings_controller.dart';
import 'package:bolui/features/notifications/presentation/screens/notification_settings_screen.dart';

import '../../support/harness.dart';
import 'notification_fakes.dart';

void main() {
  late FakeNotificationSettingsRepository repo;

  setUp(() => repo = FakeNotificationSettingsRepository());

  ProviderContainer container({bool online = true}) {
    final c = ProviderContainer(
      overrides: [
        onlineFeaturesEnabledProvider.overrideWithValue(online),
        notificationSettingsRepositoryProvider.overrideWithValue(repo),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  group('BR-PSH-01 controller', () {
    test('loads the toggles; default all on', () async {
      final c = container();
      final s = await c.read(notificationSettingsProvider.future);
      expect(s, NotificationSettings.allOn());
    });

    test('signed out: no settings and no request', () async {
      final c = container(online: false);
      expect(await c.read(notificationSettingsProvider.future), isNull);
    });

    test('a toggle changes at once and sends only that field', () async {
      final c = container();
      await c.read(notificationSettingsProvider.future);
      repo.gate = Completer<void>();
      final done = c
          .read(notificationSettingsProvider.notifier)
          .toggle(PushEvent.reaction, false);
      // Optimistic: off before the server answered.
      expect(
        c.read(notificationSettingsProvider).value!.isOn(PushEvent.reaction),
        isFalse,
      );
      repo.gate!.complete();
      expect(await done, isTrue);
      expect(repo.patches, [
        {PushEvent.reaction: false},
      ]);
      expect(NotificationSettingsDto.patch(repo.patches.single), {
        'reaction': false,
      });
    });

    test('a refused toggle rolls back, other changes stay', () async {
      final c = container();
      await c.read(notificationSettingsProvider.future);
      final n = c.read(notificationSettingsProvider.notifier);
      repo.failUpdates = true;
      repo.gate = Completer<void>();
      final first = n.toggle(PushEvent.newPost, false);
      // Another toggle succeeds while the first one waits; then the first
      // fails and only its own value goes back.
      repo.failUpdates = false;
      final gate = repo.gate!;
      repo.gate = null;
      final second = n.toggle(PushEvent.insightReady, false);
      expect(await second, isTrue);
      repo.failUpdates = true;
      gate.complete();
      expect(await first, isFalse);
      final s = c.read(notificationSettingsProvider).value!;
      expect(s.isOn(PushEvent.newPost), isTrue);
      expect(s.isOn(PushEvent.insightReady), isFalse);
    });
  });

  test('the DTO reads every field; a missing one is on', () {
    final s = NotificationSettingsDto.parse({
      'friendRequestReceived': false,
      'reaction': false,
    });
    expect(s.isOn(PushEvent.friendRequestReceived), isFalse);
    expect(s.isOn(PushEvent.reaction), isFalse);
    expect(s.isOn(PushEvent.joinRequest), isTrue);
    expect(NotificationSettingsDto.fields, hasLength(7));
  });

  group('Settings → Notifications screen', () {
    appTest('BR-PSH-01 one switch per event; turning one off sticks', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const NotificationSettingsScreen(),
        extra: [
          onlineFeaturesEnabledProvider.overrideWithValue(true),
          notificationSettingsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpAndSettle();
      for (final e in PushEvent.values) {
        expect(find.byKey(Key('notif-${e.wireName}')), findsOneWidget);
      }
      expect(find.text('Reactions'), findsOneWidget);
      await tester.tap(find.byKey(const Key('notif-reaction')));
      await tester.pumpAndSettle();
      final tile = tester.widget<SwitchListTile>(
        find.byKey(const Key('notif-reaction')),
      );
      expect(tile.value, isFalse);
      expect(repo.stored.isOn(PushEvent.reaction), isFalse);
      // Push is off in test builds: the screen says so.
      expect(find.byKey(const Key('notif-push-off')), findsOneWidget);
    });

    appTest('a failed save turns the switch back and says so', (
      tester,
      app,
    ) async {
      repo.failUpdates = true;
      await app.pump(
        tester,
        const NotificationSettingsScreen(),
        extra: [
          onlineFeaturesEnabledProvider.overrideWithValue(true),
          notificationSettingsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notif-newPost')));
      await tester.pumpAndSettle();
      final tile = tester.widget<SwitchListTile>(
        find.byKey(const Key('notif-newPost')),
      );
      expect(tile.value, isTrue);
      expect(find.text("Couldn't save the change. Try again."), findsOneWidget);
    });

    appTest('signed out asks to sign in', (tester, app) async {
      await app.pump(
        tester,
        const NotificationSettingsScreen(),
        extra: [
          onlineFeaturesEnabledProvider.overrideWithValue(false),
          notificationSettingsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notif-signed-out')), findsOneWidget);
    });
  });
}
