import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/mappers/waiting_payment_mapper.dart';
import 'package:bolui/features/capture/data/repositories/ai_reading_store_impl.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/template_store_impl.dart';
import 'package:bolui/features/capture/data/services/own_names.dart';
import 'package:bolui/features/capture/domain/entities/ai_reading.dart';
import 'package:bolui/features/capture/domain/entities/capture_template.dart';
import 'package:bolui/features/capture/domain/repositories/ai_reading_repositories.dart';
import 'package:bolui/features/capture/domain/repositories/pending_payment_repository.dart';
import 'package:bolui/features/capture/domain/repositories/template_repositories.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/usecases/ai_reading_drain.dart';
import 'package:bolui/features/capture/domain/usecases/template_sync.dart';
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

/// GET /templates and POST /feedback, answered by the test.
class FakeTemplatesApi implements CaptureTemplatesApi {
  final sinces = <String?>[];
  final sent = <List<TemplateVote>>[];
  TemplateUpdate update = const TemplateUpdate();
  bool failTemplates = false;
  bool failFeedback = false;

  @override
  Future<TemplateUpdate> templates({String? since}) async {
    sinces.add(since);
    if (failTemplates) throw StateError('offline');
    return update;
  }

  @override
  Future<void> feedback(List<TemplateVote> items) async {
    if (failFeedback) throw StateError('offline');
    sent.add(items);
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

  AiReadingDrain drain({String? profile, TemplateSync? templates}) =>
      AiReadingDrain(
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
        templates: templates,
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

  group('ADR 0025', () {
    const notPayment = AiReading(
      isPayment: false,
      confidence: 0.85,
      templateId: 'tpl-promo',
    );

    Future<void> unknownCard(String id, {bool edited = false}) => seedCard(
      db,
      id,
      amount: '50.00',
      merchant: null,
      format: 'unknown',
      pkg: 'my.com.tngdigital.ewallet',
      text: 'Get up to RM50 cashback with GOpayLater. T&C apply.',
      key: '',
      cls: 'unknown',
      aiStatus: 'pending',
      channel: 'promo',
      edited: edited,
    );

    test('the channel is sent and the answer\'s template id is kept', () async {
      await tngCard('w1');
      await db.customStatement(
        "UPDATE pending_payments SET channel = 'pay' WHERE id = 'w1'",
      );
      const withTemplate = AiReading(
        isPayment: true,
        type: PaymentType.received,
        amountSen: 10,
        currency: 'MYR',
        counterparty: 'TANING MARIO',
        counterpartyKind: AiCounterpartyKind.person,
        categoryId: 'income',
        confidence: 0.92,
        templateId: 'tpl-1',
      );
      api.answer = (_) async => {'w1': withTemplate};
      await drain().run();
      expect(api.sent.single.single.channel, 'pay');
      final r = await row('w1');
      expect(r.templateId, 'tpl-1');
      expect(waitingFromRow(r).templateId, 'tpl-1');
    });

    test(
      'a sure "not a payment" drops an unknown-format card as Not a payment',
      () async {
        await unknownCard('w1');
        api.answer = (_) async => {'w1': notPayment};
        expect(await drain().run(), AiDrainOutcome.sent);
        expect(await countRows(db, 'pending_payments'), 0);
        expect(
          await PendingPaymentRepositoryImpl(
            db,
            clock: clock,
            ids: SequentialIdGenerator(),
          ).outcomeOf('n-w1', 1796011200000),
          CardOutcome.notPayment,
        );
        // No vote for an automatic drop.
        expect(await countRows(db, 'template_feedback'), 0);
      },
    );

    test('below 0.8 the unknown card stays', () async {
      await unknownCard('w1');
      api.answer = (_) async => {
        'w1': const AiReading(isPayment: false, confidence: 0.79),
      };
      await drain().run();
      expect((await row('w1')).aiStatus, 'done');
    });

    test('a known-format card keeps the hint, not dropped', () async {
      await tngCard('w1');
      api.answer = (_) async => {'w1': notPayment};
      await drain().run();
      expect((await row('w1')).aiStatus, 'done');
    });

    test('an edited card is not dropped', () async {
      await unknownCard('w1', edited: true);
      api.answer = (_) async => {'w1': notPayment};
      await drain().run();
      expect((await row('w1')).aiStatus, 'done');
    });

    group('template sync', () {
      late FakeTemplatesApi templatesApi;
      late DriftTemplateStore store;
      late TemplateSync sync;

      setUp(() {
        templatesApi = FakeTemplatesApi();
        store = DriftTemplateStore(db, clock: clock);
        sync = TemplateSync(store: store, api: templatesApi);
      });

      const trusted = CaptureTemplate(
        id: 'tpl-1',
        app: 'my.com.tngdigital.ewallet',
        title: 'payment',
        body: 'you have paid {AMT} for {CP}.',
        isPayment: true,
        type: PaymentType.spent,
        counterpartyKind: AiCounterpartyKind.business,
        categoryId: 'food',
        amountIndex: 0,
        updatedAt: 1796011200000,
      );

      test('feedback is sent and removed; templates are fetched', () async {
        await store.queueFeedback('tpl-1', isPayment: true);
        await store.queueFeedback('tpl-2', isPayment: true);
        await store.queueFeedback('tpl-2', isPayment: false);
        templatesApi.update = const TemplateUpdate(
          serverTime: '2026-12-05T00:00:00.000Z',
          trusted: [trusted],
          promoChannels: {(app: 'my.com.tngdigital.ewallet', channel: 'promo')},
        );
        expect(await drain(templates: sync).run(), AiDrainOutcome.nothing);
        expect(
          {for (final v in templatesApi.sent.single) v.templateId: v.isPayment},
          {'tpl-1': true, 'tpl-2': false},
        );
        expect(await countRows(db, 'template_feedback'), 0);
        expect(templatesApi.sinces, [null]);
        expect(await store.trustedFor('my.com.tngdigital.ewallet'), [trusted]);
        expect(
          await store.isPromoChannel('my.com.tngdigital.ewallet', 'promo'),
          isTrue,
        );
        expect(await store.since(), '2026-12-05T00:00:00.000Z');

        // The next fetch asks for changes since; a rejected one goes and the
        // channel set is replaced.
        templatesApi.update = const TemplateUpdate(
          serverTime: '2026-12-06T00:00:00.000Z',
          rejected: {'tpl-1'},
        );
        await drain(templates: sync).run();
        expect(templatesApi.sinces.last, '2026-12-05T00:00:00.000Z');
        expect(await store.trustedFor('my.com.tngdigital.ewallet'), isEmpty);
        expect(
          await store.isPromoChannel('my.com.tngdigital.ewallet', 'promo'),
          isFalse,
        );
      });

      test('more than 50 votes go in batches of 50', () async {
        for (var i = 0; i < 60; i++) {
          await store.queueFeedback('tpl-$i', isPayment: true);
        }
        await sync.run();
        expect(templatesApi.sent.map((b) => b.length), [50, 10]);
      });

      test('failures keep the votes and do not fail the reading', () async {
        await tngCard('w1');
        api.answer = (_) async => {'w1': tngReading};
        await store.queueFeedback('tpl-1', isPayment: false);
        templatesApi
          ..failFeedback = true
          ..failTemplates = true;
        expect(await drain(templates: sync).run(), AiDrainOutcome.sent);
        expect(await countRows(db, 'template_feedback'), 1);
        expect(await store.since(), isNull);
      });

      test('the gate closed: no template call', () async {
        allowed = false;
        await drain(templates: sync).run();
        expect(templatesApi.sinces, isEmpty);
      });
    });
  });
}
