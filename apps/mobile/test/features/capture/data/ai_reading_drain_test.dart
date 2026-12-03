import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/mappers/waiting_payment_mapper.dart';
import 'package:bolui/features/capture/data/repositories/ai_reading_store_impl.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/data/services/own_names.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/repositories/ai_reading_repositories.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/usecases/ai_reading_drain.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import '../../../support/seed.dart';
import '../../../support/test_db.dart';

/// The server, answered by the test.
class FakeExtractApi implements CaptureExtractApi {
  final sent = <List<ExtractItem>>[];
  Future<Map<String, AiReading>> Function(List<ExtractItem> items)? answer;

  @override
  Future<Map<String, AiReading>> extract(List<ExtractItem> items) async {
    sent.add(items);
    final a = answer;
    if (a == null) throw StateError('503 AI_UNAVAILABLE');
    return a(items);
  }
}

const tngText = 'RM 0.10 received from TANING MARIO for ZEIN HENSON';

const tngReading = AiReading(
  isPayment: true,
  type: PaymentType.received,
  amountSen: 10,
  currency: 'MYR',
  counterparty: 'TANING MARIO',
  counterpartyKind: AiCounterpartyKind.person,
  categoryId: 'income',
  confidence: 0.92,
);

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late FakeExtractApi api;
  late MyAccountsRepositoryImpl myAccounts;
  late bool allowed;

  setUp(() async {
    db = memoryDb();
    clock = FixedClock(DateTime.utc(2026, 12, 3, 4));
    api = FakeExtractApi();
    allowed = true;
    final outbox = OutboxWriter(db, clock);
    myAccounts = MyAccountsRepositoryImpl(
      db,
      outbox,
      clock: clock,
      ids: SequentialIdGenerator(),
    );
    await myAccounts.add('ZEIN HENSON');
  });
  tearDown(() => db.close());

  AiReadingDrain drain({String? profile}) => AiReadingDrain(
    store: DriftAiReadingStore(db),
    api: api,
    allowed: () async => allowed,
    names: MyAccountsAndProfileNames(
      myAccounts: myAccounts,
      profileName: () async => profile,
    ),
    clock: clock,
    myAccounts: myAccounts,
    overrides: CounterpartyOverrideRepositoryImpl(
      db,
      OutboxWriter(db, clock),
      clock: clock,
    ),
  );

  Future<PendingPaymentRow> row(String id) => (db.select(
    db.pendingPayments,
  )..where((t) => t.id.equals(id))).getSingle();

  Future<void> tngCard(String id, {String aiStatus = 'pending'}) => seedCard(
    db,
    id,
    amount: '0.10',
    merchant: 'TANING MARIO',
    type: 'received',
    pkg: 'my.com.tngdigital.ewallet',
    text: tngText,
    key: 'taning mario',
    cls: 'unknown',
    aiStatus: aiStatus,
    title: 'Zein Henson, you received money',
  );

  test('BR-AIX-01 the gate closed (signed out): nothing is sent', () async {
    await tngCard('w1');
    allowed = false;
    expect(await drain().run(), AiDrainOutcome.gateClosed);
    expect(api.sent, isEmpty);
    expect((await row('w1')).aiStatus, 'pending');
  });

  test('a card captured signed out (skipped) is never sent', () async {
    await tngCard('w1', aiStatus: 'skipped');
    api.answer = (_) async => {'w1': tngReading};
    expect(await drain().run(), AiDrainOutcome.nothing);
    expect(api.sent, isEmpty);
  });

  test(
    'BR-AIX-02 the sent text has the holder\'s names as [ME] (My accounts and profile)',
    () async {
      await tngCard('w1');
      api.answer = (items) async => {for (final i in items) i.id: tngReading};
      await drain(profile: 'Henson Zein').run();
      final item = api.sent.single.single;
      expect(item.text, 'RM 0.10 received from TANING MARIO for [ME]');
      expect(item.title, '[ME], you received money');
      expect(item.app, 'my.com.tngdigital.ewallet');
      expect(item.postedAt, DateTime.utc(2026, 11, 30, 4));
    },
  );

  test('success: the reading is stored and merged into the card', () async {
    await tngCard('w1');
    api.answer = (items) async => {'w1': tngReading};
    expect(await drain().run(), AiDrainOutcome.sent);
    final r = await row('w1');
    expect(r.aiStatus, 'done');
    expect(aiReadingFromRow(r), tngReading);
    expect(r.counterpartyClass, CounterpartyClass.person.wireName);
    // Done cards are not sent again.
    await drain().run();
    expect(api.sent, hasLength(1));
  });

  test(
    'failure: retried with backoff on a later drain, at most 5 tries',
    () async {
      await tngCard('w1');
      expect(await drain().run(), AiDrainOutcome.failed);
      var r = await row('w1');
      expect((r.aiStatus, r.aiAttempts), ('failed', 1));

      // Within the backoff: nothing is sent.
      await drain().run();
      expect(api.sent, hasLength(1));

      for (var i = 0; i < 6; i++) {
        clock.advance(const Duration(hours: 2));
        await drain().run();
      }
      r = await row('w1');
      expect((r.aiStatus, r.aiAttempts), ('failed', 5));
      expect(api.sent, hasLength(5));

      // A missing answer for one card is a failed try for that card only.
      await tngCard('w2');
      await tngCard('w3');
      api.answer = (_) async => {'w2': tngReading};
      await drain().run();
      expect((await row('w2')).aiStatus, 'done');
      expect(
        ((await row('w3')).aiStatus, (await row('w3')).aiAttempts),
        ('failed', 1),
      );
    },
  );

  test('a card saved while the request ran is left alone', () async {
    await tngCard('w1');
    api.answer = (_) async {
      await db.customStatement("DELETE FROM pending_payments WHERE id = 'w1'");
      return {'w1': tngReading};
    };
    expect(await drain().run(), AiDrainOutcome.sent);
    expect(await countRows(db, 'pending_payments'), 0);
  });

  test('a card edited while the request ran keeps the user\'s fields', () async {
    await tngCard('w1');
    api.answer = (_) async {
      await db.customStatement(
        "UPDATE pending_payments SET edited = 1, merchant = 'Mine' WHERE id = 'w1'",
      );
      return {'w1': tngReading};
    };
    await drain().run();
    final r = await row('w1');
    expect(
      (r.merchant, r.counterpartyClass, r.aiStatus),
      ('Mine', 'unknown', 'done'),
    );
  });

  test('a second drain while the first runs sends nothing twice', () async {
    await tngCard('w1');
    api.answer = (_) async => {'w1': tngReading};
    final d = drain();
    await Future.wait([d.run(), d.run(), drain().run()]);
    expect(api.sent, hasLength(1));
  });

  test('more than 20 cards go in batches of 20', () async {
    for (var i = 0; i < 25; i++) {
      await tngCard('w$i');
    }
    api.answer = (items) async => {for (final i in items) i.id: tngReading};
    await drain().run();
    expect(api.sent.map((b) => b.length), [20, 5]);
  });
}
