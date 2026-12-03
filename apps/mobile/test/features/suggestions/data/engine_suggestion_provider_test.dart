import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/di/repositories.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/core/di/suggestions.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/check_payments/presentation/providers/check_payments_controller.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/suggestions/data/services/lookup_gate.dart';
import 'package:bolui/features/suggestions/domain/entities/suggestion_inputs.dart';
import 'package:bolui/features/suggestions/domain/repositories/suggestion_repositories.dart';
import 'package:bolui/features/suggestions/domain/suggestion_provider.dart';

import '../../../support/harness.dart';
import '../../../support/http_spy.dart';
import '../../../support/seed.dart';

/// A lookup API the test answers by hand (a slow server).
class SlowApi implements SuggestionLookupApi {
  final calls = <List<LookupItem>>[];
  final pending = <Completer<List<LookupAnswer>>>[];

  @override
  Future<List<LookupAnswer>> lookup(List<LookupItem> items) {
    calls.add(items);
    final c = Completer<List<LookupAnswer>>();
    pending.add(c);
    return c.future;
  }
}

const _allowed = CallbackLookupGate(signedIn: _yes, online: _yes);
Future<bool> _yes() async => true;

/// Three saved Food payments for [name] (memory picks Food, BR-MEM-02).
Future<void> foodHabit(AppDatabase db, String name) async {
  for (var i = 0; i < 3; i++) {
    await seedPayment(
      db,
      '$name-$i',
      name: name,
      categoryId: 'food',
      paidAt: 1796011200000 - (i + 1) * 86400000,
    );
  }
}

/// The AI reading of card [cardId] is back with category [id] (BR-AIX-05).
Future<void> readByAi(AppDatabase db, String cardId, String id, double c) =>
    (db.update(db.pendingPayments)..where((t) => t.id.equals(cardId))).write(
      PendingPaymentsCompanion(
        aiStatus: const Value('done'),
        aiIsPayment: const Value(true),
        aiType: const Value('spent'),
        aiCounterpartyKind: const Value('business'),
        aiCategoryId: Value(id),
        aiConfidence: Value(c),
      ),
    );

void main() {
  late TestApp app;
  late SlowApi api;

  setUp(() {
    app = TestApp();
    api = SlowApi();
  });
  tearDown(() => app.close());

  ProviderContainer container({bool signedIn = true}) => app.container(
    extra: [
      suggestionLookupApiProvider.overrideWithValue(api),
      if (signedIn) lookupGateProvider.overrideWithValue(_allowed),
    ],
  );

  CheckCardView cardOf(ProviderContainer c, String id) => c
      .read(checkPaymentsControllerProvider)
      .cards!
      .firstWhere((x) => x.payment.id == id);

  test(
    'TC-SUG-18 lookup takes 5 s, the user taps at 2 s: the card shows at once, the chip is added later, the tap is kept',
    () async {
      await seedCard(
        app.db,
        'c',
        merchant: 'NASI KANDAR X',
        key: 'nasi kandar x',
      );
      final c = container();
      final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();

      // BR-SUG-02: the card shows with what it has; the lookup is still out.
      expect(cardOf(c, 'c').suggestion.pickedSource, PickedSource.none);
      expect(api.calls.single, [
        const LookupItem('nasi kandar x', PaymentType.spent),
      ]);
      expect(api.pending.single.isCompleted, isFalse);

      // "2 s": the user taps Groceries.
      await c
          .read(checkPaymentsControllerProvider.notifier)
          .pickCategory('c', 'groceries');
      await pumpEventQueue();
      expect(cardOf(c, 'c').pickedCategoryId, 'groceries');

      // "5 s": the late answer arrives (a crowd pick).
      api.pending.first.complete(const [
        LookupAnswer(
          key: 'nasi kandar x',
          type: PaymentType.spent,
          crowd: CrowdResult(pickedCanonicalId: 'food', voters: 7),
        ),
      ]);
      await pumpEventQueue();
      await pumpEventQueue();
      final card = cardOf(c, 'c');
      expect(card.pickedCategoryId, 'groceries');
      expect(card.suggestion.pickedSource, PickedSource.card);
      expect(
        card.suggestion.chips
            .where((x) => x.source == ChipSource.crowd)
            .single
            .categoryId,
        'food',
      );
    },
  );

  test('a late crowd pick picks for a card the user did not touch', () async {
    await seedCard(app.db, 'c', merchant: 'KFC', key: 'kfc');
    final c = container();
    final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(cardOf(c, 'c').sure, isFalse);
    api.pending.single.complete(const [
      LookupAnswer(
        key: 'kfc',
        type: PaymentType.spent,
        crowd: CrowdResult(pickedCanonicalId: 'food', voters: 7),
      ),
    ]);
    await pumpEventQueue();
    await pumpEventQueue();
    final card = cardOf(c, 'c');
    expect(card.pickedCategoryId, 'food');
    expect(card.suggestion.pickedSource, PickedSource.crowd);
    expect(card.sure, isTrue);
  });

  test('BR-AIG-01 signed out: a business card asks nothing', () async {
    await seedCard(app.db, 'b', merchant: 'KFC', key: 'kfc');
    final out = container(signedIn: false);
    final sub = out.listen(checkPaymentsControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(out.read(checkPaymentsControllerProvider).cards, hasLength(1));
    expect(api.calls, isEmpty);
  });

  test('TC-SUG-16/17 person and unknown cards: no lookup request', () async {
    await seedCard(
      app.db,
      'p',
      merchant: 'SITI BINTI ALI',
      key: 'siti binti ali',
      cls: 'person',
    );
    await seedCard(
      app.db,
      'u',
      merchant: 'AH SENG',
      key: 'ah seng',
      cls: 'unknown',
      createdAt: 2,
    );
    final c = container();
    final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    expect(c.read(checkPaymentsControllerProvider).cards, hasLength(2));
    expect(api.calls, isEmpty);
  });

  test(
    'memory is live: saving a third Food payment makes the card picked',
    () async {
      await seedCard(app.db, 'c', merchant: 'Kopi', key: 'kopi', cls: 'person');
      await seedPayment(app.db, 'a', name: 'Kopi', categoryId: 'food');
      await seedPayment(
        app.db,
        'b',
        name: 'Kopi',
        categoryId: 'food',
        paidAt: 1796011100000,
      );
      final c = container();
      final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(cardOf(c, 'c').suggestion.pickedCategoryId, isNull);
      expect(cardOf(c, 'c').suggestion.chips.map((x) => x.categoryId), [
        'food',
      ]);
      await seedPayment(
        app.db,
        'd',
        name: 'Kopi',
        categoryId: 'food',
        paidAt: 1796011000000,
      );
      await pumpEventQueue();
      expect(cardOf(c, 'c').suggestion.pickedCategoryId, 'food');
      expect(cardOf(c, 'c').suggestion.pickedSource, PickedSource.memory);
    },
  );

  test(
    'TC-CHK-05 3 sure cards → Save all shown; 3 cards where one has only an AI chip → hidden',
    () async {
      for (final (i, name) in ['Kopi', 'Mamak', 'Roti'].indexed) {
        await foodHabit(app.db, name);
        await seedCard(
          app.db,
          name,
          merchant: name,
          key: name.toLowerCase(),
          createdAt: i,
          postTime: 1796011200000 + i * 1000,
          amount: '${i + 5}.00',
        );
      }
      final c = container(signedIn: false);
      final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      final state = c.read(checkPaymentsControllerProvider);
      expect(state.cards!.every((x) => x.sure), isTrue);
      expect(state.cards!.every((x) => x.pickedCategoryId == 'food'), isTrue);
      expect(state.canSaveAll, isTrue);

      // A fourth card whose only suggestion is its AI reading.
      await seedCard(
        app.db,
        'ai',
        merchant: 'KEDAI BARU',
        key: 'kedai baru',
        createdAt: 9,
        postTime: 1796011300000,
        amount: '9.00',
      );
      await readByAi(app.db, 'ai', 'groceries', 0.9);
      await pumpEventQueue();
      await pumpEventQueue();
      final after = c.read(checkPaymentsControllerProvider);
      final aiCard = after.cards!.firstWhere((x) => x.payment.id == 'ai');
      expect(aiCard.pickedCategoryId, 'groceries');
      expect(aiCard.suggestion.pickedSource, PickedSource.ai);
      expect(aiCard.sure, isFalse);
      expect(after.canSaveAll, isFalse);
    },
  );

  test('BR-CHK-05 Save all saves each card with its picked category', () async {
    for (final (i, name) in ['Kopi', 'Mamak'].indexed) {
      await foodHabit(app.db, name);
      await seedCard(
        app.db,
        name,
        merchant: name,
        key: name.toLowerCase(),
        createdAt: i,
        postTime: 1796011200000 + i * 1000,
        amount: '${i + 5}.00',
      );
    }
    final c = container(signedIn: false);
    final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final controller = c.read(checkPaymentsControllerProvider.notifier);
    expect(controller.saveAll(), 2);
    controller.flushHold();
    await pumpEventQueue();
    final saved =
        await (app.db.select(app.db.payments)..where(
              (t) => t.id.isNotIn([
                for (var i = 0; i < 3; i++)
                  for (final n in ['Kopi', 'Mamak']) '$n-$i',
              ]),
            ))
            .get();
    expect(saved, hasLength(2));
    expect(saved.every((p) => p.categoryId == 'food'), isTrue);
  });

  test('the engine provider is the app suggestion provider', () async {
    final c = container();
    expect(
      c.read(suggestionProviderProvider).runtimeType.toString(),
      'EngineSuggestionProvider',
    );
    await pumpEventQueue();
    expect(CounterpartyClass.business.wireName, 'business');
  });

  group('the app wiring with an HTTP spy on the API dio', () {
    late HttpSpy spy;

    setUp(() => spy = HttpSpy(respond: (_) async => {'results': []}));

    ProviderContainer wired({bool signedIn = true}) => app.container(
      extra: [
        apiDioProvider.overrideWithValue(spy.dio()),
        if (signedIn) lookupGateProvider.overrideWithValue(_allowed),
      ],
    );

    test(
      'TC-SUG-16 a person card sends nothing; a business card one POST',
      () async {
        await seedCard(
          app.db,
          'p',
          merchant: 'SITI BINTI ALI',
          key: 'siti binti ali',
          cls: 'person',
        );
        final c = wired();
        final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await pumpEventQueue();
        expect(spy.requests, isEmpty);

        await seedCard(app.db, 'b', merchant: 'KFC', key: 'kfc', createdAt: 2);
        await pumpEventQueue();
        await pumpEventQueue();
        expect(spy.requests.map((r) => r.body), [
          {
            'items': [
              {'key': 'kfc', 'type': 'spent'},
            ],
          },
        ]);
      },
    );

    test(
      'BR-ACC-01 the real gate: signed out, a business card sends nothing',
      () async {
        await seedCard(app.db, 'b', merchant: 'KFC', key: 'kfc');
        final c = wired(signedIn: false);
        final sub = c.listen(checkPaymentsControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await pumpEventQueue();
        await pumpEventQueue();
        expect(c.read(checkPaymentsControllerProvider).cards, hasLength(1));
        expect(spy.requests, isEmpty);
      },
    );
  });
}
