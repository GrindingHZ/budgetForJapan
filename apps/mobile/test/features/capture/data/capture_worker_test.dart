import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/platform/capture_host.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/data/services/capture_worker.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/capture/domain/repositories/ai_reading_repositories.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../support/fake_capture_host.dart';
import '../../../support/test_db.dart';

const maybank = 'com.maybank2u.life';
const tng = 'my.com.tngdigital.ewallet';
const wallet = 'com.google.android.apps.walletnfcrel';
const qrText =
    'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.';
const T = 1762000000000;

class SpyAiScheduler implements AiReadingScheduler {
  int calls = 0;
  bool fail = false;

  @override
  Future<void> schedule() async {
    calls++;
    if (fail) throw StateError('workmanager not initialized');
  }
}

const P = T - 60000;

QueuedNotification row(
  int id,
  String pkg,
  String text, {
  int postTime = P,
  String? key,
  String? title,
}) => QueuedNotification(
  id: id,
  logId: 'log-$id',
  packageName: pkg,
  title: title,
  text: text,
  postTime: postTime,
  notificationKey: key,
);

void main() {
  late AppDatabase db;
  late FakeCaptureHost host;
  late SharedPreferencesAsync prefs;
  late CaptureWorker worker;
  late MyAccountsRepositoryImpl myAccounts;
  late CounterpartyOverrideRepositoryImpl overrides;
  late SpyAiScheduler aiReading;

  Future<int> countPending(AppDatabase d) => countRows(d, 'pending_payments');

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    db = memoryDb();
    host = FakeCaptureHost();
    final clock = FixedClock(
      DateTime.fromMillisecondsSinceEpoch(T, isUtc: true),
    );
    final outbox = OutboxWriter(db, clock);
    myAccounts = MyAccountsRepositoryImpl(
      db,
      outbox,
      clock: clock,
      ids: SequentialIdGenerator('acc-'),
    );
    overrides = CounterpartyOverrideRepositoryImpl(db, outbox, clock: clock);
    worker = CaptureWorker(
      host: host,
      payments: PendingPaymentRepositoryImpl(
        db,
        clock: clock,
        ids: SequentialIdGenerator('card-'),
      ),
      paymentApps: PaymentApps(prefs, host),
      myAccounts: myAccounts,
      overrides: overrides,
      isSignedIn: () => SessionFlags.isSignedIn(prefs),
      aiReading: aiReading = SpyAiScheduler(),
    );
  });
  tearDown(() => db.close());

  group('ported from Koban', () {
    test(
      'a payment from a chosen app becomes a card and the log says WAITING',
      () async {
        await prefs.setStringList('payment_app_allowlist', [maybank]);
        host.queue.add(row(1, maybank, qrText, key: 'k1'));
        await worker.drain();
        expect(host.finished, [(1, 'WAITING', 'RESTORAN CONTOH · RM 15.00')]);
        expect(await countPending(db), 1);
      },
    );

    test('an app that is not chosen is skipped and acknowledged', () async {
      await prefs.setStringList('payment_app_allowlist', [tng]);
      host.queue.add(row(1, maybank, qrText));
      await worker.drain();
      expect(host.finished, [
        (1, 'SKIPPED_ALLOWLIST', 'Package not on allowlist'),
      ]);
      expect(await countPending(db), 0);
    });

    test('no chosen apps skips every app', () async {
      host.queue.addAll([row(1, maybank, qrText), row(2, tng, qrText)]);
      await worker.drain();
      expect(host.finished, [
        (1, 'SKIPPED_ALLOWLIST', 'Package not on allowlist'),
        (2, 'SKIPPED_ALLOWLIST', 'Package not on allowlist'),
      ]);
      expect(await countPending(db), 0);
    });

    test(
      'TC-CAP-08 a text with no amount is skipped and acknowledged',
      () async {
        await prefs.setStringList('payment_app_allowlist', [maybank]);
        host.queue.add(row(1, maybank, 'Your statement is ready.'));
        await worker.drain();
        expect(host.finished, [
          (1, 'SKIPPED_NO_RULE', 'No rule matched this text'),
        ]);
        expect(await countPending(db), 0);
      },
    );

    test('a row that comes again after a crash makes one card', () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await worker.drain();
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await worker.drain();
      expect(host.finished.map((f) => f.$2), ['WAITING', 'SKIPPED_DUPLICATE']);
      expect(host.finished.last.$3, 'Duplicate within dedup window');
      expect(await countPending(db), 1);
    });

    test('a save error keeps the row in the queue', () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await db.customStatement('DROP TABLE pending_payments');
      await worker.drain();
      expect(host.queue.map((r) => r.id), [1]);
      expect(host.finished, isEmpty);
      expect(host.logUpdates.single.$1, 'log-1');
      expect(host.logUpdates.single.$2, 'SKIPPED_ERROR');
    });

    test(
      'rows that arrive during a drain are handled in the same run, each one time',
      () async {
        await prefs.setStringList('payment_app_allowlist', [maybank]);
        host.queue.add(row(1, maybank, qrText, key: 'k1'));
        var added = false;
        late Future<void> second;
        host.onTake = (afterId) {
          if (afterId == 1 && !added) {
            added = true;
            second = worker.drain();
            host.queue.addAll([
              row(
                2,
                maybank,
                'Successful payment of RM 20.00 to KEDAI SATU. REF: QR000002.',
                key: 'k2',
              ),
              row(
                3,
                maybank,
                'Successful payment of RM 30.00 to KEDAI DUA. REF: QR000003.',
                key: 'k3',
              ),
            ]);
          }
        };
        await worker.drain();
        await second;
        expect(host.finished.map((f) => f.$1), [1, 2, 3]);
        expect(host.finished.map((f) => f.$2), [
          'WAITING',
          'WAITING',
          'WAITING',
        ]);
        expect(await countPending(db), 3);
      },
    );

    test('a drain after a takeQueue error works', () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      var failed = false;
      host.onTake = (afterId) {
        if (!failed) {
          failed = true;
          throw StateError('channel down');
        }
      };
      await expectLater(worker.drain(), throwsStateError);
      expect(host.finished, isEmpty);
      await worker.drain();
      expect(host.finished, [(1, 'WAITING', 'RESTORAN CONTOH · RM 15.00')]);
    });
  });

  group('BoLui additions (12.3)', () {
    test('the card gets the key, class and own transfer', () async {
      await prefs.setStringList('payment_app_allowlist', [tng]);
      host.queue.addAll([
        row(
          1,
          tng,
          'ALI BIN ABU has transferred RM 10.00 to you. Tap here to check the transaction details.',
          key: 'a',
        ),
        row(
          2,
          tng,
          'RM20.00 has been reloaded to your Touch ’n Go eWallet balance.',
          key: 'b',
          postTime: P + 3600000,
        ),
      ]);
      await worker.drain();
      final rows = await db.select(db.pendingPayments).get();
      expect(
        rows.map(
          (r) => (r.counterpartyKey, r.counterpartyClass, r.ownTransfer),
        ),
        [
          ('ali bin abu', 'person', false),
          ('your touch n go ewallet balance', 'unknown', true),
        ],
      );
    });

    test(
      'a counterparty in My accounts is an own transfer (BR-OWN-01)',
      () async {
        await prefs.setStringList('payment_app_allowlist', [maybank]);
        await myAccounts.add('AHMAD BIN ALI');
        host.queue.add(
          row(
            1,
            maybank,
            "You've transferred RM 50.00 to AHMAD BIN ALI",
            key: 'k',
          ),
        );
        await worker.drain();
        expect(
          (await db.select(db.pendingPayments).getSingle()).ownTransfer,
          isTrue,
        );
      },
    );

    test("the user's shop/person setting wins (BR-KEY-02)", () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      await overrides.set('restoran contoh', CounterpartyClass.person);
      host.queue.add(row(1, maybank, qrText, key: 'k'));
      await worker.drain();
      expect(
        (await db.select(db.pendingPayments).getSingle()).counterpartyClass,
        'person',
      );
    });

    test(
      'TC-CAP-12 a Google Wallet tap reads the shop from the queue row title',
      () async {
        await prefs.setStringList('payment_app_allowlist', [wallet]);
        host.queue.add(
          row(
            1,
            wallet,
            'RM 12.50 with Visa ••1234',
            key: 'g',
            title: 'Jaya Grocer',
          ),
        );
        await worker.drain();
        final card = await db.select(db.pendingPayments).getSingle();
        expect(
          (card.merchant, card.format, card.counterpartyClass),
          ('Jaya Grocer', 'known', 'business'),
        );
        expect(host.finished.single.$3, 'Jaya Grocer · RM 12.50');
      },
    );

    test(
      'signed in: a business key goes to suggestion_lookup_queue; a person never does',
      () async {
        await prefs.setStringList('payment_app_allowlist', [maybank, tng]);
        await prefs.setBool(SessionFlags.signedInKey, true);
        host.queue.addAll([
          row(1, maybank, qrText, key: 'k1'),
          row(
            2,
            tng,
            'ALI BIN ABU has transferred RM 10.00 to you.',
            key: 'k2',
            postTime: P + 3600000,
          ),
        ]);
        await worker.drain();
        final queued = await db.select(db.suggestionLookupQueue).get();
        expect(queued.map((r) => r.counterpartyKey), ['restoran contoh']);
      },
    );

    test(
      'BR-AIX-06 signed in: the card waits for AI reading and a run is scheduled',
      () async {
        await prefs.setStringList('payment_app_allowlist', [wallet]);
        await prefs.setBool(SessionFlags.signedInKey, true);
        aiReading.fail = true;
        host.queue.add(
          row(1, wallet, 'RM 9.90 with Visa •••• 1234', title: 'ZUS Coffee'),
        );
        await worker.drain();
        final card = await db.select(db.pendingPayments).getSingle();
        expect(
          (card.aiStatus, card.notificationTitle),
          ('pending', 'ZUS Coffee'),
        );
        // A failed schedule does not undo the card; the app sends it later.
        expect(aiReading.calls, 1);
        expect(host.finished.single.$2, 'WAITING');
      },
    );

    test('BR-AIX-01 signed out: the card is never sent to the AI', () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await worker.drain();
      expect(
        (await db.select(db.pendingPayments).getSingle()).aiStatus,
        'skipped',
      );
      expect(aiReading.calls, 0);
    });

    test('signed out: nothing is queued for a lookup', () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await worker.drain();
      expect(await countRows(db, 'suggestion_lookup_queue'), 0);
    });
  });

  test(
    'a manual payment in the payments table is still found by the duplicate check',
    () async {
      await prefs.setStringList('payment_app_allowlist', [maybank]);
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: 'm1',
              amount: Decimal.parse('15.00'),
              type: 'spent',
              paidAt: P + 60000,
              source: 'manual',
              dedupKey: 'manual:m1',
              createdAt: T,
              updatedAt: T,
              counterpartyName: const Value('KEDAI'),
            ),
          );
      host.queue.add(row(1, maybank, qrText, key: 'k1'));
      await worker.drain();
      expect(host.finished.single.$2, 'SKIPPED_DUPLICATE');
    },
  );
}
