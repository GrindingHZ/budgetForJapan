import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/features/sync/data/datasources/local/sync_local_store.dart';
import 'package:bolui/features/sync/domain/usecases/sync_engine.dart';

import '../../support/fake_sync_server.dart';
import '../../support/seed.dart';
import '../../support/sync_phone.dart';

void main() {
  late FakeSyncServer server;
  late SyncPhone a;

  setUp(() {
    server = FakeSyncServer();
    a = SyncPhone(server, name: 'device-A');
  });
  tearDown(() => a.close());

  test(
    'TC-SYN-01 five payments saved offline are all applied after reconnect',
    () async {
      a.api.offline = true;
      for (var i = 1; i <= 5; i++) {
        await a.savePayment('p$i');
      }
      final offline = await a.sync();
      expect(offline.outcome, SyncOutcome.retryLater);
      expect(await a.outboxCount(), 5);

      a.api.offline = false;
      final r = await a.sync();
      expect(r.outcome, SyncOutcome.ok);
      expect(r.pushed, 5);
      expect(await a.outboxCount(), 0);
      expect((await a.payments()).map((p) => p.syncState).toSet(), {'synced'});
      expect(server.count, 5);
      final status = await a.store.status();
      expect(status.pending, 0);
      expect(status.lastSuccessAt, isNotNull);
    },
  );

  test(
    'TR-SYN-02 applied keeps the row dirty when it changed again during the push',
    () async {
      await a.savePayment('p1');
      await a.sync(); // first run: pull (no cursor) + push
      a.clock.advance(const Duration(seconds: 5));
      await a.savePayment('p1', note: 'first');
      a.api.beforePush = () async {
        a.clock.advance(const Duration(seconds: 5));
        await a.savePayment('p1', note: 'second');
      };
      await a.engine.run();
      // The first edit was applied, but the row changed again while it was
      // in flight: it stays dirty with its new outbox row (the pull keeps it).
      final p = (await a.payment('p1'))!;
      expect(p.syncState, 'dirty');
      expect(p.note, 'second');
      expect(await a.outboxCount(), 1);
      expect(server.record('payment', 'p1')!.data['note'], 'first');
      await a.sync();
      expect(await a.outboxCount(), 0);
      expect((await a.payment('p1'))!.syncState, 'synced');
      expect(server.record('payment', 'p1')!.data['note'], 'second');
    },
  );

  test(
    'TC-SYN-03 A edits at t1, B at t2 > t1, A pushes last: A gets stale and shows B',
    () async {
      final b = SyncPhone(server, name: 'device-B');
      addTearDown(b.close);
      await a.savePayment('p1', note: 'start');
      await a.sync();
      await b.sync();
      expect((await b.payment('p1'))!.note, 'start');

      a.clock.advance(const Duration(minutes: 1)); // t1
      await a.savePayment('p1', note: 'A edit');
      b.clock.advance(const Duration(minutes: 2)); // t2 > t1
      await b.savePayment('p1', note: 'B edit');
      await b.sync();
      final r = await a.sync();
      expect(r.outcome, SyncOutcome.ok);
      final p = (await a.payment('p1'))!;
      expect(p.note, 'B edit');
      expect(p.syncState, 'synced');
      expect(await a.outboxCount(), 0);
    },
  );

  test(
    'TC-SYN-04 equal updatedAt on two devices: the higher deviceId wins',
    () async {
      final b = SyncPhone(server, name: 'device-B');
      addTearDown(b.close);
      await a.savePayment('p1', note: 'A');
      await b.savePayment('p1', note: 'B');
      await a.sync();
      await b.sync(); // device-B-1 > device-A-1: applied
      await a.sync();
      expect(server.record('payment', 'p1')!.data['note'], 'B');
      expect((await a.payment('p1'))!.note, 'B');
      expect((await b.payment('p1'))!.note, 'B');
    },
  );

  test(
    'TC-SYN-06 a delete on phone A reaches phone B as a tombstone',
    () async {
      final b = SyncPhone(server, name: 'device-B');
      addTearDown(b.close);
      await a.savePayment('p1');
      await a.sync();
      await b.sync();
      expect((await b.payment('p1'))!.deletedAt, isNull);

      a.clock.advance(const Duration(minutes: 1));
      await a.savePayment('p1', deletedAt: a.clock.nowMs());
      await a.sync();
      await b.sync();
      final p = (await b.payment('p1'))!;
      expect(p.deletedAt, isNotNull);
      expect(p.syncState, 'synced');
    },
  );

  test(
    'TC-SYN-07 1,200 changes are pulled in 3 pages and the cursor advances',
    () async {
      for (var i = 0; i < 1200; i++) {
        server.put('my_account', 'acc-$i', {
          'counterpartyKey': 'k$i',
          'label': 'K$i',
        }, updatedAtMs: 1000 + i);
      }
      final r = await a.sync();
      expect(r.pulled, 1200);
      expect(a.api.pullSince.take(3), [null, '500', '1000']);
      expect(await a.store.cursor(), '1200');
      expect((await a.db.select(a.db.myAccounts).get()).length, 1200);
    },
  );

  test(
    'TC-SYN-08 first sign-in merges phone and server data without duplicates',
    () async {
      // The phone: a payment captured before sign-in, the same payment the
      // server already has (same dedupKey, another id), and a renamed default.
      await a.savePayment('local-only', dedupKey: 'd-local');
      await a.savePayment('local-twin', dedupKey: 'd-shared', note: 'phone');
      final food = await (a.db.select(
        a.db.categories,
      )..where((c) => c.id.equals('food'))).getSingle();
      await a.writer.saveCategory(food.copyWith(name: 'Makan'));
      final transport = await (a.db.select(
        a.db.categories,
      )..where((c) => c.id.equals('transport'))).getSingle();
      a.clock.advance(const Duration(seconds: 1));
      await a.writer.saveCategory(transport.copyWith(name: 'Phone transport'));

      // The server: the twin under its own id, a later rename of transport and
      // an older rename of food.
      final t = a.clock.nowMs();
      server.put('payment', 'server-twin', {
        ...paymentWire(dedupKey: 'd-shared'),
        'note': 'server',
      }, updatedAtMs: t - 10000);
      server.put('category', 'food', {
        ...categoryWire('Food old name'),
      }, updatedAtMs: t - 60000);
      server.put('category', 'transport', {
        ...categoryWire('Server transport'),
      }, updatedAtMs: t + 60000);

      final r = await a.sync();
      expect(r.outcome, SyncOutcome.ok);
      // Pull first, then push (TR-SYN-05).
      expect(a.api.pullSince.first, isNull);

      final rows = await a.payments();
      expect(rows.map((p) => p.dedupKey).toList()..sort(), [
        'd-local',
        'd-shared',
      ]);
      expect(
        rows.firstWhere((p) => p.dedupKey == 'd-shared').id,
        'server-twin',
      );
      expect(server.record('payment', 'local-only'), isNotNull);
      // Default categories merge by last write.
      Future<String> name(String id) async => (await (a.db.select(
        a.db.categories,
      )..where((c) => c.id.equals(id))).getSingle()).name;
      expect(await name('food'), 'Makan');
      expect(server.record('category', 'food')!.data['name'], 'Makan');
      expect(await name('transport'), 'Server transport');
      expect(await a.outboxCount(), 0);
    },
  );

  test(
    'TC-SYN-10 an unknown category is rejected and listed in Sync issues',
    () async {
      await a.savePayment('p1', categoryId: 'no-such-category');
      await a.savePayment('p2');
      final r = await a.sync();
      expect(r.outcome, SyncOutcome.ok);
      final issues = await a.store.watchIssues().first;
      expect(issues, hasLength(1));
      expect(issues.single.entityId, 'p1');
      expect(issues.single.errorCode, 'VALIDATION_FAILED');
      expect(issues.single.attempts, 1);
      expect((await a.store.status()).issues, 1);
      // The rejected row is not sent again by itself.
      final pushes = a.api.pushes;
      await a.sync();
      expect(a.api.pushes, pushes);

      // Retry: sent again (still rejected); Discard: dropped, phone copy kept.
      await a.store.retryIssue(issues.single.seq);
      await a.sync();
      expect(a.api.pushes, pushes + 1);
      final again = await a.store.watchIssues().first;
      await a.store.discardIssue(again.single.seq);
      expect(await a.outboxCount(), 0);
      expect((await a.payment('p1'))!.categoryId, 'no-such-category');
    },
  );

  test(
    'TC-SYN-11 a cursor older than the tombstone window does a full re-pull',
    () async {
      await a.savePayment('keep');
      await a.savePayment('gone');
      await a.sync();
      expect(await a.store.cursor(), isNotNull);
      // Long offline: the server purged old tombstones (and "gone" with them).
      server.forget('payment', 'gone');
      server.put(
        'payment',
        'new',
        paymentWire(dedupKey: 'd-new'),
        updatedAtMs: 5,
      );
      server.purgeTombstones();

      final r = await a.sync();
      expect(r.outcome, SyncOutcome.ok);
      expect(a.api.pullSince, contains(null));
      expect((await a.payment('new')), isNotNull);
      expect((await a.payment('keep'))!.deletedAt, isNull);
      expect((await a.payment('gone'))!.deletedAt, isNotNull);
      // Untouched defaults were never on the server and stay.
      final food = await (a.db.select(
        a.db.categories,
      )..where((c) => c.id.equals('food'))).getSingle();
      expect(food.deletedAt, isNull);
    },
  );

  test(
    'TR-SYN-03 a dirty local copy with a later updatedAt is kept on pull',
    () async {
      await a.sync();
      final t = a.clock.nowMs();
      await a.savePayment('p1', note: 'local newer');
      server.put('payment', 'p1', {
        ...paymentWire(dedupKey: 'dedup-p1'),
        'note': 'server older',
      }, updatedAtMs: t - 1000);
      // Pull only (the outbox push comes back stale if the server is newer).
      await a.store.applyPulled(server.record('payment', 'p1')!);
      expect((await a.payment('p1'))!.note, 'local newer');
      expect(await a.outboxCount(), 1);

      server.put('payment', 'p1', {
        ...paymentWire(dedupKey: 'dedup-p1'),
        'note': 'server newer',
      }, updatedAtMs: t + 1000);
      await a.store.applyPulled(server.record('payment', 'p1')!);
      final p = (await a.payment('p1'))!;
      expect(p.note, 'server newer');
      expect(p.syncState, 'synced');
      // The local change lost: its outbox row is gone.
      expect(await a.outboxCount(), 0);
      // notificationKey is not on the wire: the local one stays.
      expect(p.notificationKey, 'n-p1');
    },
  );

  test(
    'TR-SYN-06 a counterparty override tombstone removes the local row',
    () async {
      await a.writer.saveCounterpartyOverride(
        CounterpartyOverrideRow(
          counterpartyKey: 'ali',
          counterpartyClass: 'person',
          updatedAt: 0,
          syncState: 'dirty',
        ),
      );
      await a.sync();
      expect(
        server.record('counterparty_override', 'ali')!.data['class'],
        'person',
      );
      server.put(
        'counterparty_override',
        'ali',
        {'counterpartyKey': 'ali', 'class': 'person'},
        updatedAtMs: a.clock.nowMs() + 1000,
        deletedAtMs: a.clock.nowMs() + 1000,
      );
      await a.sync();
      expect(await a.db.select(a.db.counterpartyOverrides).get(), isEmpty);
    },
  );

  test(
    'network and 5xx errors are retryLater; 426 and 403 are blocked',
    () async {
      await a.savePayment('p1');
      a.api.failStatus = 503;
      expect((await a.sync()).outcome, SyncOutcome.retryLater);
      a.api.failStatus = 426;
      final up = await a.sync();
      expect(up.outcome, SyncOutcome.blocked);
      expect(up.errorCode, 'UPGRADE_REQUIRED');
      a.api.failStatus = 403;
      expect((await a.sync()).outcome, SyncOutcome.blocked);
      a.api.failStatus = null;
      expect((await a.sync()).outcome, SyncOutcome.ok);
      expect(await a.outboxCount(), 0);
    },
  );

  test(
    'TC-SYN-02 a lost push response sent again stays one row (idempotent)',
    () async {
      await a.savePayment('p1');
      await a.sync();
      final entries = await a.store.pushable(10);
      expect(entries, isEmpty);
      // The same change again (as a retried POST would): applied, one row.
      await a.savePayment('p1');
      final again = await a.store.pushable(10);
      server.push('device-A-1', again);
      final second = server.push('device-A-1', again);
      expect(second.single.status.name, 'applied');
      expect(server.count, 1);
    },
  );

  test(
    'Keep and merge re-queues every record with new payment ids (BR-ACC-07)',
    () async {
      await a.savePayment('p1');
      await a.sync();
      await a.db
          .into(a.db.myAccounts)
          .insert(
            MyAccountsCompanion.insert(
              id: 'acc1',
              counterpartyKey: 'tng ewallet',
              label: 'TNG',
              updatedAt: 5,
              syncState: const Value('synced'),
            ),
          );
      expect(await a.local.hasData(), isTrue);
      await a.local.prepareMergeIntoNewAccount();
      final rows = await a.payments();
      expect(rows.single.id, isNot('p1'));
      expect(rows.single.syncState, 'dirty');
      final outbox = await a.db.select(a.db.syncOutbox).get();
      expect(outbox.map((o) => o.entity).toSet(), {'payment', 'my_account'});
      expect(await a.store.cursor(), isNull);
    },
  );

  test(
    'Remove deletes the synced data and seeds the defaults again (BR-ACC-07)',
    () async {
      await a.savePayment('p1');
      await a.sync();
      await a.local.removeAll();
      expect(await a.payments(), isEmpty);
      expect(await a.outboxCount(), 0);
      expect(await a.store.cursor(), isNull);
      expect(await a.local.hasData(), isFalse);
      expect(await a.db.select(a.db.categories).get(), isNotEmpty);
    },
  );

  test('Remove also drops the waiting cards, dropped log, cached suggestions '
      'and post links of the previous account (BR-ACC-07)', () async {
    var linksCleared = false;
    final local = DriftLocalAccountData(
      a.db,
      clock: a.clock,
      ids: a.ids,
      alsoRemove: [() async => linksCleared = true],
    );
    await seedCard(a.db, 'w1');
    expect(await local.hasData(), isTrue);
    await a.db
        .into(a.db.droppedNotifications)
        .insert(
          DroppedNotificationsCompanion.insert(dedupKey: 'd1', droppedAt: 1),
        );
    await a.db
        .into(a.db.suggestionCache)
        .insert(
          SuggestionCacheCompanion.insert(
            counterpartyKey: 'zus',
            type: 'spent',
            fetchedAt: 1,
          ),
        );
    await a.db
        .into(a.db.suggestionLookupQueue)
        .insert(
          SuggestionLookupQueueCompanion.insert(
            counterpartyKey: 'zus',
            type: 'spent',
            enqueuedAt: 1,
          ),
        );

    await local.removeAll();

    expect(await a.db.select(a.db.pendingPayments).get(), isEmpty);
    expect(await a.db.select(a.db.droppedNotifications).get(), isEmpty);
    expect(await a.db.select(a.db.suggestionCache).get(), isEmpty);
    expect(await a.db.select(a.db.suggestionLookupQueue).get(), isEmpty);
    expect(linksCleared, isTrue);
    expect(await local.hasData(), isFalse);
  });

  test('a run asked for during a run makes one more run after it', () async {
    await a.savePayment('p1');
    late Future<SyncReport> second;
    a.api.beforePush = () async {
      second = a.engine.run();
    };
    final first = await a.engine.run();
    expect(identical(await second, first), isTrue);
    // pull (first) + push + pull, then the extra run: push skipped + pull.
    expect(a.api.pulls, 3);
  });
}

Map<String, Object?> paymentWire({required String dedupKey}) => {
  'amount': '9.90',
  'currency': 'MYR',
  'type': 'spent',
  'ownTransfer': false,
  'counterpartyName': 'Jaya Grocer',
  'counterpartyKey': 'jaya grocer',
  'counterpartyClass': 'business',
  'categoryId': 'groceries',
  'note': null,
  'paidAt': '2026-11-30T03:00:00.000Z',
  'source': 'notification',
  'sourcePackage': 'com.maybank2u.life',
  'rawNotificationText': 'SPENT RM 9.90',
  'notificationKey': null,
  'dedupKey': dedupKey,
  'captureFormat': 'known',
  'edited': false,
  'hiddenFromLeaderboards': false,
  'createdAt': '2026-11-30T03:00:00.000Z',
};

Map<String, Object?> categoryWire(String name) => {
  'name': name,
  'type': 'spent',
  'bucket': 'needs',
  'countsAsIncome': false,
  'canonicalId': null,
  'colorHex': '#E5483B',
  'isDefault': true,
  'archived': false,
  'sortOrder': 0,
};
