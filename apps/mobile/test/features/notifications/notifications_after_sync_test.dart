import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/notifications.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:bolui/features/sync/data/services/background_sync.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_sync_server.dart';
import '../../support/harness.dart';
import 'notification_fakes.dart';

void main() {
  late TestApp app;
  late FakeSyncApi api;
  late FakeNotificationServer server;
  late FakeLocalNotifier notifier;

  setUp(() {
    app = TestApp();
    api = FakeSyncApi(FakeSyncServer());
    server = FakeNotificationServer(2);
    notifier = FakeLocalNotifier();
  });
  tearDown(() => app.close());

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  List<Override> fakes() => [
    syncApiProvider.overrideWithValue(api),
    notificationsRepositoryProvider.overrideWithValue(
      NotificationsRepositoryImpl(server.remote(), app.prefs),
    ),
    localNotifierProvider.overrideWithValue(notifier),
  ];

  test(
    'a successful sync shows new notifications; a failed one does not',
    () async {
      final c = app.container(
        extra: [
          ...fakes(),
          notificationUserProvider.overrideWithValue(() async => 'user-1'),
        ],
      );
      c.read(syncSchedulerProvider).start();
      await settle();
      expect(notifier.shown, hasLength(2));

      server.count = 3;
      api.offline = true;
      await c.read(syncSchedulerProvider).requestNow();
      await settle();
      expect(notifier.shown, hasLength(2));
      expect(server.afters, [null]);
    },
  );

  test('the background task shows them for the signed-in user', () async {
    final store = PrefsSessionStore(app.prefs);
    await store.setSignedIn(true);
    await store.setCachedMe(testMe(needsConsent: false, username: 'mei'));
    final code = await runBackgroundSync(
      makeContainer: () => ProviderContainer(
        overrides: [
          ...app.overrides,
          ...fakes(),
          authGatewayProvider.overrideWithValue(
            FakeAuthGateway(
              restored: const AuthSession(
                method: AuthMethod.clerk,
                subject: 'clerk_1',
              ),
            ),
          ),
          backgroundNotificationUser,
        ],
      ),
    );
    expect(code, SyncRunResultCode.ok);
    expect(notifier.shown, hasLength(2));
    expect(
      await NotificationsRepositoryImpl(
        server.remote(),
        app.prefs,
      ).cursor('user-1'),
      '2',
    );
  });

  test('the background task signed out fetches nothing', () async {
    final code = await runBackgroundSync(
      makeContainer: () => ProviderContainer(
        overrides: [...app.overrides, ...fakes(), backgroundNotificationUser],
      ),
    );
    expect(code, SyncRunResultCode.signedOut);
    expect(server.spy.requests, isEmpty);
  });
}
