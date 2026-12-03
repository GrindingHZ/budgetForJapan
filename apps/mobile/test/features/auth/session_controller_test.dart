import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/auth/domain/entities/me.dart';
import 'package:bolui/features/auth/presentation/providers/session_controller.dart';
import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/payments/presentation/providers/activity_controller.dart';
import 'package:bolui/features/sync/data/datasources/local/sync_local_store.dart';
import 'package:bolui/features/sync/data/mappers/sync_mappers.dart';
import 'package:bolui/features/sync/domain/usecases/sync_engine.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_sync_server.dart';
import '../../support/harness.dart';
import '../../support/sync_phone.dart';
import '../../support/test_db.dart';

void main() {
  late TestApp app;
  late FakeAuthGateway gateway;
  late FakeAccountRepository repo;
  late RecordingHooks hooks;

  setUp(() {
    app = TestApp();
    gateway = FakeAuthGateway();
    repo = FakeAccountRepository(testMe());
    hooks = RecordingHooks();
  });
  tearDown(() => app.close());

  Future<ProviderContainer> start() async {
    final c = app.container(
      extra: [
        authGatewayProvider.overrideWithValue(gateway),
        accountRepositoryProvider.overrideWithValue(repo),
        sessionHooksProvider.overrideWithValue(hooks),
      ],
    );
    c.read(sessionControllerProvider);
    while (c.read(sessionControllerProvider).stage == SessionStage.loading) {
      await pumpEventQueue();
    }
    return c;
  }

  SessionController ctl(ProviderContainer c) =>
      c.read(sessionControllerProvider.notifier);
  SessionStage stage(ProviderContainer c) =>
      c.read(sessionControllerProvider).stage;

  test('a container disposed during the restore writes nothing', () async {
    gateway = FakeAuthGateway(
      restored: const AuthSession(method: AuthMethod.clerk, subject: 'clerk_1'),
    );
    final c = ProviderContainer(
      overrides: [
        ...app.overrides,
        authGatewayProvider.overrideWithValue(gateway),
        accountRepositoryProvider.overrideWithValue(repo),
        sessionHooksProvider.overrideWithValue(hooks),
      ],
    );
    c.read(onlineFeaturesEnabledProvider);
    c.dispose();
    await pumpEventQueue();
    expect(hooks.events, isEmpty);
  });

  test('the session flag key is the one the capture isolate reads', () {
    expect(SessionKeys.signedIn, SessionFlags.signedInKey);
  });

  test(
    'BR-PRV-01 no sync before I agree; declining stays signed out',
    () async {
      final c = await start();
      expect(stage(c), SessionStage.signedOut);
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.consent);
      expect(hooks.events, isEmpty);
      expect(c.read(onlineFeaturesEnabledProvider), isFalse);
      expect(await SessionFlags.isSignedIn(app.prefs), isFalse);

      await ctl(c).declineUpload();
      expect(stage(c), SessionStage.signedOut);
      expect(gateway.signOuts, 1);
      expect(hooks.events, isEmpty);
      expect(repo.updates, isEmpty);
    },
  );

  test('closing the flow half-way signs out of the provider', () async {
    final c = await start();
    await ctl(c).verifyEmailCode('424242');
    await ctl(c).agreeToUpload();
    expect(stage(c), SessionStage.profile);

    await ctl(c).abandonSignIn();
    expect(stage(c), SessionStage.signedOut);
    expect(gateway.signOuts, 1);
    expect(gateway.current, isNull);
    expect(hooks.events, isEmpty);

    // Nothing to end once signed in.
    await ctl(c).verifyEmailCode('424242');
    await ctl(c).submitProfile(username: 'meiling', displayName: 'Mei');
    await ctl(c).abandonSignIn();
    expect(stage(c), SessionStage.signedIn);
    expect(gateway.signOuts, 1);
  });

  test(
    'TC-AUTH-06 consent, then the username step once, then signed in',
    () async {
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      await ctl(c).agreeToUpload();
      expect(repo.updates.single['consentVersion'], '1');
      expect(stage(c), SessionStage.profile);
      expect(await ctl(c).checkUsername('arif'), UsernameAvailability.taken);
      expect(
        await ctl(c).checkUsername('9lives'),
        UsernameAvailability.invalid,
      );
      expect(
        await ctl(c).checkUsername('MeiLing'),
        UsernameAvailability.available,
      );
      await expectLater(
        ctl(c).submitProfile(username: 'arif', displayName: 'Mei'),
        throwsA(isA<ApiFailure>()),
      );
      expect(stage(c), SessionStage.profile);
      await ctl(
        c,
      ).submitProfile(username: 'MeiLing', displayName: ' Mei Ling ');
      expect(repo.updates.last['username'], 'meiling');
      expect(repo.updates.last['displayName'], 'Mei Ling');
      expect(stage(c), SessionStage.signedIn);
      expect(hooks.events, ['in']);
      expect(c.read(onlineFeaturesEnabledProvider), isTrue);
      expect(await SessionFlags.isSignedIn(app.prefs), isTrue);

      // Sign out and in again: no consent, no username step.
      await ctl(c).signOut();
      expect(hooks.events, ['in', 'out']);
      expect(await SessionFlags.isSignedIn(app.prefs), isFalse);
      final updates = repo.updates.length;
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.signedIn);
      expect(repo.updates.length, updates);
    },
  );

  test(
    'a restart signed in with consent opens signed in (also offline)',
    () async {
      repo.current = testMe(username: 'meiling', needsConsent: false);
      var c = await start();
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.signedIn);
      c.dispose();

      gateway = FakeAuthGateway(
        restored: const AuthSession(
          method: AuthMethod.clerk,
          subject: 'clerk_1',
        ),
      );
      repo.meFails = const NetworkFailure('offline');
      hooks = RecordingHooks();
      c = await start();
      expect(stage(c), SessionStage.signedIn);
      expect(c.read(sessionControllerProvider).me!.username, 'meiling');
      expect(hooks.events, ['in']);
    },
  );

  test(
    'BR-ACC-07 another account on a phone with data asks first; Remove clears it',
    () async {
      final phone = await _withLocalData(app);
      repo.current = testMe(
        id: 'user-1',
        username: 'meiling',
        needsConsent: false,
      );
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.signedIn);
      await ctl(c).signOut();

      repo.current = testMe(
        id: 'user-2',
        username: 'arif',
        needsConsent: false,
      );
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.differentAccount);
      await ctl(c).removePhoneData();
      expect(stage(c), SessionStage.signedIn);
      expect(await countRows(app.db, 'payments'), 0);
      expect(phone, isNotNull);
    },
  );

  test(
    'BR-ACC-07 Keep and merge queues the phone data for the new account',
    () async {
      await _withLocalData(app);
      await app.db.delete(app.db.syncOutbox).go();
      await app.prefs.setString(SessionKeys.lastAccountId, 'user-1');
      repo.current = testMe(
        id: 'user-2',
        username: 'arif',
        needsConsent: false,
      );
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.differentAccount);
      await ctl(c).keepAndMerge();
      expect(stage(c), SessionStage.signedIn);
      expect(await countRows(app.db, 'payments'), 1);
      expect(await countRows(app.db, 'sync_outbox'), 1);
    },
  );

  test(
    'BR-ACC-06 the first sign-in with local data asks nothing (it uploads)',
    () async {
      await _withLocalData(app);
      repo.current = testMe(username: 'meiling', needsConsent: false);
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.signedIn);
      expect(await countRows(app.db, 'sync_outbox'), 1);
    },
  );

  test(
    'TR-AUT-01 a second 401 signs out of online features, data stays',
    () async {
      await _withLocalData(app);
      repo.current = testMe(username: 'meiling', needsConsent: false);
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      await ctl(c).onUnauthorized();
      final s = c.read(sessionControllerProvider);
      expect(s.stage, SessionStage.signedOut);
      expect(s.expired, isTrue);
      expect(hooks.events, ['in', 'out']);
      expect(await SessionFlags.isSignedIn(app.prefs), isFalse);
      expect(await countRows(app.db, 'payments'), 1);
    },
  );

  test(
    'an account switch on an empty phone pulls the new account from scratch',
    () async {
      final servers = {'user-1': FakeSyncServer(), 'user-2': FakeSyncServer()};
      final now = app.clock.now().millisecondsSinceEpoch;
      servers['user-2']!
        ..put('payment', 'b1', _wirePayment('b1'), updatedAtMs: now)
        ..put('payment', 'b2', _wirePayment('b2'), updatedAtMs: now);
      // Account A only has changes the phone does not keep (a tombstone),
      // so its pull moves the cursor past B's changes.
      servers['user-1']!
        ..put('payment', 'a1', _wirePayment('a1'), updatedAtMs: now)
        ..put(
          'payment',
          'a1',
          _wirePayment('a1'),
          updatedAtMs: now + 1,
          deletedAtMs: now + 1,
        )
        ..put('payment', 'a2', _wirePayment('a2'), updatedAtMs: now)
        ..put(
          'payment',
          'a2',
          _wirePayment('a2'),
          updatedAtMs: now + 1,
          deletedAtMs: now + 1,
        );
      final store = DriftSyncStore(app.db, clock: app.clock, ids: app.ids);
      SyncEngine engine(FakeSyncApi api) =>
          SyncEngine(api: api, store: store, clock: app.clock);

      repo.current = testMe(id: 'user-1', username: 'mei', needsConsent: false);
      final c = await start();
      await ctl(c).verifyEmailCode('424242');
      await engine(FakeSyncApi(servers['user-1']!)).run();
      expect(await store.cursor(), isNotNull);
      expect(await countRows(app.db, 'payments'), 0);

      await ctl(c).signOut();
      repo.current = testMe(
        id: 'user-2',
        username: 'arif',
        needsConsent: false,
      );
      await ctl(c).verifyEmailCode('424242');
      expect(stage(c), SessionStage.signedIn);
      expect(await store.cursor(), isNull);

      final b = FakeSyncApi(servers['user-2']!);
      await engine(b).run();
      expect(b.pullSince.first, isNull);
      expect(await countRows(app.db, 'payments'), 2);
    },
  );

  test('per-account UI state starts over after an account switch', () async {
    await _withLocalData(app);
    repo.current = testMe(username: 'meiling', needsConsent: false);
    final c = await start();
    final ids = <String?>[];
    c.listen(sessionUserIdProvider, (_, id) => ids.add(id));
    await ctl(c).verifyEmailCode('424242');
    expect(c.read(sessionUserIdProvider), 'user-1');

    final thisMonth = c.read(planMonthProvider);
    c.read(planMonthProvider.notifier).previous();
    c.read(activityControllerProvider.notifier).setQuery('zus');
    c.read(activityControllerProvider.notifier).setAllTime(true);
    // A profile change is the same account: nothing starts over.
    await ctl(c).changeDisplayName('Mei');
    expect(c.read(planMonthProvider), isNot(thisMonth));

    await ctl(c).signOut();
    repo.current = testMe(id: 'user-2', username: 'arif', needsConsent: false);
    await ctl(c).verifyEmailCode('424242');
    expect(stage(c), SessionStage.differentAccount);
    expect(c.read(sessionUserIdProvider), isNull);
    await ctl(c).removePhoneData();

    expect(ids, ['user-1', null, 'user-2']);
    expect(c.read(planMonthProvider), thisMonth);
    final activity = c.read(activityControllerProvider);
    expect(activity.filter.query, '');
    expect(activity.allTime, isFalse);
  });

  test('BR-ACC-08 delete needs the typed username; phone data stays', () async {
    await _withLocalData(app);
    repo.current = testMe(username: 'meiling', needsConsent: false);
    final c = await start();
    await ctl(c).verifyEmailCode('424242');
    await expectLater(
      ctl(c).deleteAccount('meilin'),
      throwsA(isA<ValidationFailure>()),
    );
    expect(repo.deletes, 0);
    await ctl(c).deleteAccount('MeiLing');
    expect(repo.deletes, 1);
    expect(stage(c), SessionStage.signedOut);
    expect(await countRows(app.db, 'payments'), 1);
  });

  test('BR-ACC-05 the username cannot change again within 30 days', () async {
    repo.current = testMe(
      username: 'meiling',
      needsConsent: false,
      usernameChangeAllowedAt: testNow.add(const Duration(days: 3)),
    );
    final c = await start();
    await ctl(c).verifyEmailCode('424242');
    await expectLater(
      ctl(c).changeUsername('mei.ling'),
      throwsA(isA<ValidationFailure>()),
    );
    await ctl(c).changeDisplayName('Mei');
    expect(c.read(sessionControllerProvider).me!.displayName, 'Mei');
  });
}

/// A payment saved before sign-in (with its outbox row).
Future<Object> _withLocalData(TestApp app) => OutboxWriter(
  app.db,
  app.clock,
).savePayment(paymentRow('p1', now: app.clock.now().millisecondsSinceEpoch));

Map<String, Object?> _wirePayment(String id) => SyncMappers.paymentToWire(
  paymentRow(id, now: testNow.millisecondsSinceEpoch),
);
