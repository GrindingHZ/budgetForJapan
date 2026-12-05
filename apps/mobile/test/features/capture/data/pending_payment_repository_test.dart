import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/open_database.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/domain/entities/capture_input.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_key.dart';
import 'package:bolui/features/capture/domain/rules/dedup_key_generator.dart';
import 'package:bolui/features/capture/domain/rules/parsed_expense.dart';
import 'package:bolui/features/capture/domain/rules/payment_rules.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/capture/domain/usecases/build_capture_input.dart';

import '../../../support/test_db.dart';

const maybank = 'com.maybank2u.life';
const tng = 'my.com.tngdigital.ewallet';
const qrText =
    'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.';
const T = 1762000000000;
const P = T - 60000;
const day = 86400000;

ParsedExpense parsed(
  String amount,
  String? merchant, {
  TransactionType type = TransactionType.withdraw,
  bool clear = true,
}) => ParsedExpense(
  amount: Decimal.parse(amount),
  currency: 'MYR',
  merchant: merchant,
  confidence: ParseConfidence.high,
  transactionType: type,
  directionClear: clear,
);

final rm15 = parsed('15.00', 'RESTORAN CONTOH');
final rm15Key = DedupKeyGenerator.generate(
  packageName: maybank,
  amount: Decimal.parse('15.00'),
  merchant: 'RESTORAN CONTOH',
  postTime: P,
);

CaptureInput input(
  ParsedExpense p, {
  String pkg = maybank,
  int postTime = P,
  String? key = 'k1',
  bool lookup = false,
}) => CaptureInput(
  parsed: p,
  format: CaptureFormat.known,
  rawText: qrText,
  sourcePackage: pkg,
  postTime: postTime,
  notificationKey: key,
  counterpartyKey: CounterpartyKey.of(p.merchant),
  counterpartyClass: CounterpartyClass.business,
  ownTransfer: false,
  enqueueLookup: lookup,
);

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late PendingPaymentRepositoryImpl repo;
  var seq = 0;

  setUp(() {
    db = memoryDb();
    clock = FixedClock(DateTime.fromMillisecondsSinceEpoch(T, isUtc: true));
    repo = PendingPaymentRepositoryImpl(
      db,
      clock: clock,
      ids: SequentialIdGenerator('card-'),
    );
  });
  tearDown(() => db.close());

  /// A saved payment (Koban addExpense). [deleted] is Koban's DISMISSED.
  Future<void> addPayment({
    String amount = '15.00',
    String merchant = 'RESTORAN CONTOH',
    String type = 'spent',
    String pkg = maybank,
    int postTime = P,
    String dedupKey = 'other',
    String? notificationKey,
    bool deleted = false,
  }) => db
      .into(db.payments)
      .insert(
        PaymentsCompanion.insert(
          id: 'e${seq++}',
          amount: Decimal.parse(amount),
          type: type,
          counterpartyName: Value(merchant),
          paidAt: postTime,
          source: 'notification',
          sourcePackage: Value(pkg),
          rawNotificationText: const Value('x'),
          notificationKey: Value(notificationKey),
          dedupKey: dedupKey,
          createdAt: T,
          updatedAt: T,
          deletedAt: Value(deleted ? T : null),
        ),
      );

  Future<void> addCard(
    String id, {
    String dedupKey = 'c',
    String? key,
    int postTime = P,
    String amount = '99.00',
    String? merchant = 'X',
    int createdAt = T,
  }) => db
      .into(db.pendingPayments)
      .insert(
        PendingPaymentsCompanion.insert(
          id: id,
          amount: Decimal.parse(amount),
          currency: 'MYR',
          merchant: Value(merchant),
          transactionType: 'spent',
          sourcePackage: maybank,
          rawNotificationText: 'x',
          notificationPostTime: postTime,
          notificationKey: Value(key),
          dedupKey: dedupKey,
          format: 'known',
          createdAt: createdAt,
        ),
      );

  Future<void> addMarker(String dedupKey, int droppedAt, {String? key}) => db
      .into(db.droppedNotifications)
      .insert(
        DroppedNotificationsCompanion.insert(
          dedupKey: dedupKey,
          notificationKey: Value(key),
          droppedAt: droppedAt,
        ),
      );

  Future<String?> capture(
    ParsedExpense p, {
    String pkg = maybank,
    int postTime = P,
    String? key = 'k1',
    PendingPaymentRepositoryImpl? r,
  }) => (r ?? repo).capture(input(p, pkg: pkg, postTime: postTime, key: key));

  Future<int> cards() => countRows(db, 'pending_payments');

  group('ported from Koban', () {
    test(
      'a new payment becomes a waiting card with the BoLui columns',
      () async {
        final id = await repo.capture(input(rm15));
        final row = await db
            .customSelect('SELECT * FROM pending_payments')
            .getSingle();
        expect(row.data, {
          'id': id,
          'amount': '15.00',
          'currency': 'MYR',
          'merchant': 'RESTORAN CONTOH',
          'transactionType': 'spent',
          'sourcePackage': maybank,
          'rawNotificationText': qrText,
          'notificationPostTime': P,
          'notificationKey': 'k1',
          'dedupKey': rm15Key,
          'format': 'known',
          'categoryId': null,
          'likelyPromotion': 0,
          'createdAt': T,
          'edited': 0,
          'directionUnclear': 0,
          'counterpartyKey': 'restoran contoh',
          'counterpartyClass': 'business',
          'ownTransfer': 0,
          'categoryHint': null,
          'note': null,
          'notificationTitle': null,
          'aiStatus': 'skipped',
          'aiAttempts': 0,
          'aiNextAttemptAt': 0,
          'aiIsPayment': null,
          'aiType': null,
          'aiAmountSen': null,
          'aiCurrency': null,
          'aiCounterparty': null,
          'aiCounterpartyKind': null,
          'aiCategoryId': null,
          'aiConfidence': null,
          'channel': null,
          'templateId': null,
        });
      },
    );

    test(
      'a payment with the same notification key and post time blocks the card',
      () async {
        await addPayment(notificationKey: 'k1', amount: '1.00', merchant: 'Z');
        expect(await capture(rm15), isNull);
        expect(await cards(), 0);
      },
    );

    test(
      'the same notification key with another post time makes a new card',
      () async {
        await addPayment(
          notificationKey: 'k1',
          postTime: P - 600000,
          amount: '1.00',
          merchant: 'Z',
        );
        expect(await capture(rm15), isA<String>());
        expect(await cards(), 1);
      },
    );

    test(
      'a deleted payment does not block by notification key or amount',
      () async {
        await addPayment(notificationKey: 'k1', deleted: true);
        expect(await capture(rm15), isA<String>());
        expect(await cards(), 1);
      },
    );

    test(
      'a payment with the same dedup key blocks only from 30 minutes before the post time',
      () async {
        await addPayment(
          dedupKey: rm15Key,
          amount: '1.00',
          merchant: 'Z',
          postTime: P - 1740000,
        );
        expect(await capture(rm15), isNull);
        await db.delete(db.payments).go();
        await addPayment(
          dedupKey: rm15Key,
          amount: '1.00',
          merchant: 'Z',
          postTime: P - 1800001,
        );
        expect(await capture(rm15), isA<String>());
      },
    );

    test(
      'a deleted payment with the same dedup key still blocks the card',
      () async {
        await addPayment(
          dedupKey: rm15Key,
          amount: '1.00',
          merchant: 'Z',
          deleted: true,
        );
        expect(await capture(rm15), isNull);
      },
    );

    test(
      'the same amount and direction within 5 minutes blocks a spend from another app',
      () async {
        await addPayment(pkg: tng, merchant: 'OTHER', postTime: P + 300000);
        expect(await capture(rm15), isNull);
        await db.delete(db.payments).go();
        await addPayment(pkg: tng, merchant: 'OTHER', postTime: P + 300001);
        expect(await capture(rm15), isA<String>());
      },
    );

    test('a receive is blocked only by the same sender', () async {
      await addPayment(amount: '50.00', merchant: 'ALI', type: 'received');
      final ali = parsed('50.00', 'ALI', type: TransactionType.receive);
      final mei = parsed('50.00', 'MEI', type: TransactionType.receive);
      expect(await capture(ali), isNull);
      expect(await capture(mei, key: 'k2'), isA<String>());
    });

    test(
      'a waiting card with the same keys or the same amount blocks a second card',
      () async {
        await addCard('c1', dedupKey: rm15Key);
        expect(await capture(rm15), isNull);
        await db.delete(db.pendingPayments).go();
        await addCard('c2', key: 'k1', postTime: P);
        expect(await capture(rm15), isNull);
        await db.delete(db.pendingPayments).go();
        await addCard('c3', amount: '15.00', postTime: P + 300000);
        expect(await capture(rm15), isNull);
        await db.delete(db.pendingPayments).go();
        await addCard('c4', amount: '15.00', postTime: P + 300001);
        expect(await capture(rm15), isA<String>());
      },
    );

    test('a dropped payment does not come back', () async {
      await addMarker(rm15Key, T);
      expect(await capture(rm15), isNull);
      await db.delete(db.droppedNotifications).go();
      await addMarker('other', T, key: 'k1@$P');
      expect(await capture(rm15), isNull);
      expect(await cards(), 0);
    });

    test('drop markers older than 30 days are deleted at capture', () async {
      await addMarker(rm15Key, T - 2592000001);
      await addMarker('keep', T - 2592000000);
      expect(await capture(rm15), isA<String>());
      final left = await db
          .customSelect('SELECT dedupKey FROM dropped_notifications')
          .get();
      expect(left.map((r) => r.data['dedupKey']).toList(), ['keep']);
    });

    test(
      'a text with no clear direction makes a card with directionUnclear 1',
      () async {
        await capture(parsed('15.00', 'RESTORAN CONTOH', clear: false));
        final row = await db
            .customSelect('SELECT directionUnclear FROM pending_payments')
            .getSingle();
        expect(row.data['directionUnclear'], 1);
      },
    );

    test('force capture skips every check and uses a forced key', () async {
      await addPayment(dedupKey: rm15Key, notificationKey: 'k1');
      await repo.forceCapture(input(rm15));
      final row = await db
          .customSelect(
            'SELECT dedupKey, notificationKey, amount, createdAt FROM pending_payments',
          )
          .getSingle();
      expect(row.data['dedupKey'], startsWith('forced:'));
      expect(row.data['notificationKey'], isNull);
      expect(row.data['amount'], '15.00');
      expect(row.data['createdAt'], T);
    });

    test('force capture saves a received-from text as Received', () async {
      // "Payment" is a debit word, but "received from" says the money came in.
      const text =
          'Payment received. RM 69.00 received from TEST PERSON for TEST OWNER';
      final match = PaymentRules.match('com.example.wallet', text) as Matched;
      await repo.forceCapture(
        buildCaptureInput(
          match: match,
          rawText: text,
          sourcePackage: 'com.example.wallet',
          postTime: P,
          notificationKey: null,
          overrideFor: (_) => null,
          myAccountKeys: const {},
          signedIn: false,
        ),
      );
      final card = (await repo.watchWaiting().first).single;
      expect(card.type.name, 'received');
      expect(card.directionUnclear, false);
    });

    test('one tap announced by Google Wallet and by the card app is one '
        'card, whichever arrives first', () async {
      const walletPkg = 'com.google.android.apps.walletnfcrel';
      const walletText = 'MYR 42.00 with my little mushy cuty';
      const cardPkg = 'com.example.cardapp';
      const cardText =
          '42.00 MYR at MANNA DOSIRAK. \$10.27 from your balance, '
          '\$0.21 cashback. Tap to see more';
      CaptureInput from(String pkg, String text, String? title, int at) =>
          buildCaptureInput(
            match: PaymentRules.match(pkg, text, title: title) as Matched,
            rawText: text,
            sourcePackage: pkg,
            postTime: at,
            notificationKey: '$pkg@$at',
            overrideFor: (_) => null,
            myAccountKeys: const {},
            signedIn: false,
            title: title,
          );
      final first = await repo.capture(
        from(cardPkg, cardText, 'Card payment', P),
      );
      final second = await repo.capture(
        from(walletPkg, walletText, 'MANNA DOSIRAK', P + 2000),
      );
      expect(first, isNotNull);
      expect(second, isNull);
      final card = (await repo.watchWaiting().first).single;
      expect(card.amount, Decimal.parse('42.00'));
    });

    test('waiting cards come oldest first', () async {
      await addCard('new', dedupKey: 'a', createdAt: T + 2);
      await addCard('old', dedupKey: 'b', createdAt: T);
      await addCard('mid', dedupKey: 'c', createdAt: T + 1);
      final list = await repo.watchWaiting().first;
      expect(list.map((p) => p.id).toList(), ['old', 'mid', 'new']);
      expect((await repo.waiting()).length, 3);
    });
  });

  group('duplicates (spec 17.2)', () {
    test(
      'TC-DUP-01 the same notification key and post time twice makes one card',
      () async {
        expect(await capture(rm15), isA<String>());
        expect(await capture(rm15), isNull);
        expect(await cards(), 1);
      },
    );

    test(
      'TC-DUP-02 Maybank and TnG both report Spent RM 30.00 within 5 min: one card',
      () async {
        final maybankRm30 = parsed('30.00', 'ALI BIN ABU');
        final tngRm30 = parsed('30.00', 'ALI BIN ABU');
        expect(await capture(maybankRm30, key: 'm1'), isA<String>());
        expect(
          await capture(tngRm30, pkg: tng, key: 't1', postTime: P + 120000),
          isNull,
        );
        expect(await cards(), 1);
      },
    );

    // Two apps: one app in one 30-minute bucket is BR-DUP-02 (Koban keeps the
    // shop out of the dedup key), whatever the sender.
    test(
      'TC-DUP-03 two Received RM 20.00 from different names within 5 min: two cards',
      () async {
        expect(
          await capture(
            parsed('20.00', 'ALI', type: TransactionType.receive),
            key: 'r1',
          ),
          isA<String>(),
        );
        expect(
          await capture(
            parsed('20.00', 'MEI', type: TransactionType.receive),
            pkg: tng,
            key: 'r2',
            postTime: P + 60000,
          ),
          isA<String>(),
        );
        expect(await cards(), 2);
      },
    );

    test(
      'TC-DUP-04 the same app and amount in one 30-minute bucket, different text: one card',
      () async {
        // 10 minutes earlier is outside the ±5-minute window but in P's bucket.
        final later = P - 10 * 60000;
        expect(
          later ~/ (30 * 60000),
          P ~/ (30 * 60000),
          reason: 'same 30-minute bucket',
        );
        expect(
          await capture(parsed('15.00', 'RESTORAN CONTOH'), key: 'a'),
          isA<String>(),
        );
        expect(
          await capture(
            parsed('15.00', 'KEDAI LAIN'),
            key: 'b',
            postTime: later,
          ),
          isNull,
        );
        expect(await cards(), 1);
      },
    );

    test(
      'TC-DUP-05 a dropped card reposted on day 29 makes no card; on day 31 a card',
      () async {
        await addMarker(rm15Key, T, key: 'k1@$P');
        clock.set(
          DateTime.fromMillisecondsSinceEpoch(T + 29 * day, isUtc: true),
        );
        expect(await capture(rm15), isNull);
        clock.set(
          DateTime.fromMillisecondsSinceEpoch(T + 31 * day, isUtc: true),
        );
        expect(await capture(rm15), isA<String>());
      },
    );

    test(
      'TC-DUP-06 UI and capture connections insert the same payment at once: exactly one row, 100 runs',
      () async {
        final dir = Directory.systemTemp.createTempSync('bolui_capture');
        final file = File('${dir.path}/bolui.db');
        final a = AppDatabase(
          NativeDatabase.createInBackground(file, setup: configureConnection),
        );
        final b = AppDatabase(
          NativeDatabase.createInBackground(file, setup: configureConnection),
        );
        try {
          await a.customSelect('SELECT 1').get();
          await b.customSelect('SELECT 1').get();
          final mode = await a.customSelect('PRAGMA journal_mode').getSingle();
          expect(mode.data.values.single, 'wal');
          final repoA = PendingPaymentRepositoryImpl(
            a,
            clock: clock,
            ids: SequentialIdGenerator('a-'),
          );
          final repoB = PendingPaymentRepositoryImpl(
            b,
            clock: clock,
            ids: SequentialIdGenerator('b-'),
          );
          // The capture worker keeps a row that hit a lock and tries it again
          // (up to 5 times), so a busy lock on a slow machine is retried here too.
          Future<String?> captureRetrying(
            ParsedExpense p,
            PendingPaymentRepositoryImpl r,
            String key,
            int postTime,
          ) async {
            for (var attempt = 1; ; attempt++) {
              try {
                return await capture(p, r: r, key: key, postTime: postTime);
              } catch (e) {
                final busy =
                    '$e'.contains('database is locked') ||
                    '$e'.contains('SQLITE_BUSY');
                if (!busy || attempt == 5) rethrow;
              }
            }
          }

          for (var run = 0; run < 100; run++) {
            // A new payment each run: other amount, key and post time.
            final p = parsed('${run + 1}.00', 'KEDAI $run');
            final postTime = P + run * day;
            final ids = await Future.wait([
              captureRetrying(p, repoA, 'n$run', postTime),
              captureRetrying(p, repoB, 'n$run', postTime),
            ]);
            expect(
              ids.whereType<String>().length,
              1,
              reason: 'run $run returned $ids',
            );
          }
          final n = await a
              .customSelect('SELECT COUNT(*) AS n FROM pending_payments')
              .getSingle();
          expect(n.data['n'], 100);
        } finally {
          await a.close();
          await b.close();
          dir.deleteSync(recursive: true);
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });

  group('BoLui additions', () {
    test(
      'TC-SUG-19/12.3 a business key is queued for a lookup in the same transaction',
      () async {
        await repo.capture(input(rm15, lookup: true));
        final rows = await db.select(db.suggestionLookupQueue).get();
        expect(rows.map((r) => (r.counterpartyKey, r.type, r.enqueuedAt)), [
          ('restoran contoh', 'spent', T),
        ]);
        // A duplicate queues nothing more and the key is there once.
        await repo.capture(
          input(
            parsed('8.00', 'RESTORAN CONTOH'),
            key: 'k9',
            postTime: P + day,
            lookup: true,
          ),
        );
        expect((await db.select(db.suggestionLookupQueue).get()).length, 1);
      },
    );

    test('no lookup row without the flag', () async {
      await repo.capture(input(rm15));
      expect(await countRows(db, 'suggestion_lookup_queue'), 0);
    });

    test('an edit of the name gives a new key and class', () async {
      final id = await repo.capture(input(rm15));
      final card = (await repo.byId(id!))!;
      await repo.update(card.copyWith(merchant: 'SITI BINTI ALI'));
      final after = (await repo.byId(id))!;
      expect(after.counterpartyKey, 'siti binti ali');
      expect(after.counterpartyClass, CounterpartyClass.person);
      expect(after.edited, isTrue);
      // The shop is not part of the dedup key (Koban).
      expect(after.dedupKey, card.dedupKey);
    });

    test(
      'drop writes the 30-day marker with the post time key and removes the card',
      () async {
        final id = await repo.capture(input(rm15));
        await repo.drop((await repo.byId(id!))!);
        final marker = (await db.select(db.droppedNotifications).get()).single;
        expect(marker.dedupKey, rm15Key);
        expect(marker.notificationKey, 'k1@$P');
        expect(marker.droppedAt, T);
        expect(await cards(), 0);
      },
    );
  });
}
