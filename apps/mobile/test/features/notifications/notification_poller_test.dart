import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:bolui/features/notifications/domain/usecases/notification_poller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'notification_fakes.dart';

void main() {
  late SharedPreferencesAsync prefs;
  late FakeNotificationServer server;
  late NotificationsRepositoryImpl repo;
  late FakeLocalNotifier notifier;
  String? user;

  NotificationPoller poller({int pageSize = 50}) => NotificationPoller(
    repository: repo,
    notifier: notifier,
    userId: () async => user,
    pageSize: pageSize,
  );

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    server = FakeNotificationServer(0);
    repo = NotificationsRepositoryImpl(server.remote(), prefs);
    notifier = FakeLocalNotifier(prefs: prefs);
    user = 'user-1';
  });

  test('follows nextCursor until all new items are shown', () async {
    server.count = 5;
    expect(await poller(pageSize: 2).run(), 5);
    expect(notifier.shown.map((s) => s.notification.id), [
      'n1',
      'n2',
      'n3',
      'n4',
      'n5',
    ]);
    expect(server.afters, [null, '2', '4']);
    expect(server.spy.requests.first.path, '/v1/me/notifications');
    expect(server.spy.requests.first.query, {'limit': 2});
    expect(await repo.cursor('user-1'), '5');

    // The next run starts after the saved cursor; nothing new, nothing shown.
    expect(await poller(pageSize: 2).run(), 0);
    expect(server.afters.last, '5');
    expect(notifier.shown, hasLength(5));
  });

  test('an empty page keeps the saved cursor', () async {
    server.count = 2;
    await poller().run();
    expect(await repo.cursor('user-1'), '2');
    expect(await poller().run(), 0);
    expect(await poller().run(), 0);
    expect(server.afters, [null, '2', '2']);
    expect(await repo.cursor('user-1'), '2');
  });

  test('nothing in the last 24 hours saves no cursor', () async {
    await poller().run();
    expect(await repo.cursor('user-1'), isNull);
    expect(
      await prefs.getString(NotificationsRepositoryImpl.cursorKey),
      isNull,
    );
  });

  test('a shown notification opens its route', () async {
    server.count = 1;
    await poller().run();
    expect(notifier.shown.single.location, '/posts/p1');
    expect(notifier.shown.single.notification.title, 'BoLui');
    expect(
      notifier.shown.single.notification.body,
      'Mei Ling shared a payment',
    );
  });

  test('the cursor is saved only after a page is shown', () async {
    server.count = 4;
    await poller(pageSize: 2).run();
    expect(notifier.shown.map((s) => s.storedCursor), [null, null, '2', '2']);
  });

  test('a crash while showing keeps the old cursor', () async {
    server.count = 4;
    notifier.failAt = 3;
    await poller(pageSize: 2).run();
    expect(await repo.cursor('user-1'), '2');
    notifier.failAt = null;
    await poller(pageSize: 2).run();
    expect(notifier.shown.map((s) => s.notification.id), [
      'n1',
      'n2',
      'n3',
      'n4',
    ]);
  });

  test('signed out or without consent: no fetch', () async {
    server.count = 3;
    user = null;
    expect(await poller().run(), 0);
    expect(server.spy.requests, isEmpty);
    expect(notifier.shown, isEmpty);
  });

  test('another user starts without the cursor; clear forgets it', () async {
    server.count = 3;
    await poller().run();
    expect(await repo.cursor('user-1'), '3');

    user = 'user-2';
    await poller().run();
    expect(server.afters.last, isNull);
    expect(await repo.cursor('user-1'), isNull);
    expect(await repo.cursor('user-2'), '3');

    await repo.clearCursor();
    expect(await repo.cursor('user-2'), isNull);
  });

  test(
    'sign out and in again refetches 24 hours but shows nothing twice',
    () async {
      server.count = 3;
      await poller().run();
      await repo.clearCursor(); // sign-out (SyncCoordinator.onLeave)
      server.count = 4;
      expect(await poller().run(), 1);
      expect(server.afters.last, isNull);
      expect(notifier.shown.map((s) => s.notification.id), [
        'n1',
        'n2',
        'n3',
        'n4',
      ]);
    },
  );

  test('a data clear forgets the cursor and shows the last 24 hours', () async {
    server.count = 2;
    await poller().run();
    await prefs.clear(); // Android "Clear data"
    expect(await repo.cursor('user-1'), isNull);
    expect(await poller().run(), 2);
    expect(server.afters.last, isNull);
  });

  test('the shown ids keep only the newest', () async {
    for (var i = 0; i < NotificationsRepositoryImpl.maxShown + 2; i++) {
      await repo.markShown('n$i');
    }
    final ids = await repo.shownIds();
    expect(ids, hasLength(NotificationsRepositoryImpl.maxShown));
    expect(ids, isNot(contains('n0')));
    expect(ids, contains('n${NotificationsRepositoryImpl.maxShown + 1}'));
  });

  test('runs at the same time share one fetch', () async {
    server.count = 2;
    final p = poller();
    final results = await Future.wait([p.run(), p.run()]);
    expect(results, [2, 2]);
    expect(notifier.shown, hasLength(2));
  });
}
