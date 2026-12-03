import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/di/repositories.dart';
import 'package:bolui/features/check_payments/presentation/providers/check_payments_controller.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/suggestions/domain/suggestion_provider.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

/// A suggestion source the test drives: memory picks, then a late AI chip.
class FakeSuggestions implements SuggestionProvider {
  final controllers = <String, StreamController<CardSuggestion>>{};
  final requests = <SuggestionRequest>[];

  @override
  Stream<CardSuggestion> watch(SuggestionRequest request) {
    requests.add(request);
    return (controllers[request.counterpartyKey] ??=
            StreamController<CardSuggestion>.broadcast())
        .stream;
  }

  void emit(String key, CardSuggestion s) => controllers[key]!.add(s);
}

void main() {
  late TestApp app;
  late FakeSuggestions suggestions;

  setUp(() {
    app = TestApp();
    suggestions = FakeSuggestions();
  });
  tearDown(() => app.close());

  test(
    'the suggestion provider seam: a memory pick makes cards sure and Save all possible',
    () async {
      await seedCard(app.db, 'a', createdAt: 1);
      await seedCard(
        app.db,
        'b',
        merchant: 'KOPI',
        key: 'kopi',
        amount: '8.00',
        createdAt: 2,
        postTime: 1796007600000,
      );
      // Swap the provider like the SuggestionEngine agent will.
      final container = app.container(
        extra: [suggestionProviderProvider.overrideWithValue(suggestions)],
      );
      final sub = container.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      expect(container.read(checkPaymentsControllerProvider).cards!.length, 2);
      expect(
        container.read(checkPaymentsControllerProvider).canSaveAll,
        isFalse,
      );
      expect(
        suggestions.requests.map((r) => (r.counterpartyKey, r.type)),
        containsAll([
          ('restoran contoh', PaymentType.spent),
          ('kopi', PaymentType.spent),
        ]),
      );

      const memory = CardSuggestion(
        pickedCategoryId: 'food',
        pickedSource: PickedSource.memory,
      );
      suggestions.emit('restoran contoh', memory);
      suggestions.emit('kopi', memory);
      await pumpEventQueue();
      final state = container.read(checkPaymentsControllerProvider);
      expect(state.cards!.every((c) => c.sure), isTrue);
      expect(state.canSaveAll, isTrue);

      // BR-SUG-02: a late AI chip is added; an AI option alone never picks.
      suggestions.emit(
        'kopi',
        const CardSuggestion(
          chips: [SuggestionChip(categoryId: 'food', source: ChipSource.ai)],
        ),
      );
      await pumpEventQueue();
      expect(
        container.read(checkPaymentsControllerProvider).canSaveAll,
        isFalse,
      );

      // Save all saves with the picked category.
      suggestions.emit('kopi', memory);
      await pumpEventQueue();
      expect(
        container.read(checkPaymentsControllerProvider.notifier).saveAll(),
        2,
      );
      container.read(checkPaymentsControllerProvider.notifier).flushHold();
      await container.read(paymentChecksProvider).idle;
      final saved = await app.db.select(app.db.payments).get();
      expect(saved.map((p) => p.categoryId), ['food', 'food']);
    },
  );

  test('a swipe hides the card at once and Undo brings it back', () async {
    await seedCard(app.db, 'a');
    final container = app.container();
    final sub = container.listen(checkPaymentsControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue();
    final ctl = container.read(checkPaymentsControllerProvider.notifier);
    expect(ctl.swipe('a', save: true), 'RESTORAN CONTOH');
    expect(container.read(checkPaymentsControllerProvider).cards, isEmpty);
    expect(container.read(checkPaymentsControllerProvider).handled, 1);
    expect(ctl.undo(), isTrue);
    expect(container.read(checkPaymentsControllerProvider).cards!.length, 1);
    expect(ctl.undo(), isFalse);
  });

  test(
    'BR-CHK-04 picking a type clears direction unclear and drops a category of the other type',
    () async {
      await seedCard(
        app.db,
        'u',
        unclear: true,
        categoryId: 'food',
        format: 'unknown',
      );
      final container = app.container();
      final sub = container.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      final ctl = container.read(checkPaymentsControllerProvider.notifier);
      expect(ctl.swipe('u', save: true), isNull);
      await ctl.setType('u', PaymentType.received);
      final row = await app.db.select(app.db.pendingPayments).getSingle();
      expect(
        (row.transactionType, row.directionUnclear, row.categoryId, row.edited),
        ('received', false, null, true),
      );
    },
  );

  test(
    'BR-OWN-02 own transfer on a card and add the name to My accounts',
    () async {
      await seedCard(
        app.db,
        'a',
        merchant: 'AHMAD BIN ALI',
        key: 'ahmad bin ali',
      );
      final container = app.container();
      final sub = container.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      final ctl = container.read(checkPaymentsControllerProvider.notifier);
      await ctl.setOwnTransfer('a', true);
      expect(
        (await app.db.select(app.db.pendingPayments).getSingle()).ownTransfer,
        isTrue,
      );
      expect(await ctl.addToMyAccounts('AHMAD BIN ALI'), isTrue);
      expect(
        await ctl.addToMyAccounts('Ahmad bin Ali'),
        isFalse,
        reason: 'same key',
      );
      final acc = await app.db.select(app.db.myAccounts).getSingle();
      expect((acc.counterpartyKey, acc.syncState), ('ahmad bin ali', 'dirty'));
    },
  );

  test(
    'the rows read again (resume, capture isolate) keep one card per payment',
    () async {
      await seedCard(app.db, 'a', createdAt: 1);
      final container = app.container();
      final sub = container.listen(checkPaymentsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      final writes = container.read(externalWritesProvider);

      for (var i = 0; i < 3; i++) {
        app.db.markTablesUpdated({app.db.pendingPayments});
        await writes.checkNow();
        await pumpEventQueue();
      }
      await seedCard(
        app.db,
        'b',
        merchant: 'KOPI',
        key: 'kopi',
        amount: '8.00',
        createdAt: 2,
        postTime: 1796007600000,
      );
      app.db.markTablesUpdated({app.db.pendingPayments});
      await pumpEventQueue();

      final ids = [
        for (final c in container.read(checkPaymentsControllerProvider).cards!)
          c.payment.id,
      ];
      expect(ids, ['a', 'b']);
    },
  );
}
