import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/drift_unit_of_work.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/capture/domain/entities/capture_input.dart';
import 'package:bolui/features/capture/domain/entities/waiting_payment.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_key.dart';
import 'package:bolui/features/capture/domain/rules/dedup_key_generator.dart';
import 'package:bolui/features/capture/domain/rules/parsed_expense.dart';
import 'package:bolui/features/capture/domain/rules/types.dart';
import 'package:bolui/features/check_payments/domain/check_rules.dart';
import 'package:bolui/features/check_payments/domain/payment_checks.dart';
import 'package:bolui/features/payments/data/repositories/payment_repository_impl.dart';

import '../../../support/test_db.dart';

const maybank = 'com.maybank2u.life';
const qrText =
    'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.';
final T = DateTime.utc(2026, 11, 13, 4).millisecondsSinceEpoch;
final P = T - 60000;

/// Drift streams do not run under fakeAsync, so the tests use real time. The
/// window is long, so a slow run cannot end it: the tests end it with
/// flushHold. Only the timer test uses [timerHold]. (Koban)
const longHold = Duration(minutes: 1);
const timerHold = Duration(milliseconds: 500);

Decimal d(String v) => Decimal.parse(v);

ParsedExpense parsed(
  String amount,
  String? merchant, {
  TransactionType type = TransactionType.withdraw,
}) => ParsedExpense(
  amount: d(amount),
  currency: 'MYR',
  merchant: merchant,
  confidence: ParseConfidence.high,
  transactionType: type,
  directionClear: true,
);

void main() {
  late AppDatabase db;
  late PendingPaymentRepositoryImpl pending;
  late PaymentRepositoryImpl payments;
  late PaymentChecks checks;
  late List<ConfirmResult> results;

  void useChecks(Duration hold) {
    checks = PaymentChecks(
      pending: pending,
      payments: payments,
      unitOfWork: DriftUnitOfWork(db),
      hold: hold,
    );
    results = [];
    final sub = checks.results.listen(results.add);
    addTearDown(sub.cancel);
  }

  setUp(() {
    db = memoryDb();
    final clock = FixedClock(
      DateTime.fromMillisecondsSinceEpoch(T, isUtc: true),
    );
    pending = PendingPaymentRepositoryImpl(
      db,
      clock: clock,
      ids: SequentialIdGenerator('card-'),
    );
    payments = PaymentRepositoryImpl(
      db,
      OutboxWriter(db, clock),
      clock: clock,
      ids: SequentialIdGenerator('pay-'),
    );
    useChecks(longHold);
  });
  tearDown(() async {
    checks.undo();
    await checks.idle;
    await db.close();
  });

  Future<String> card({
    String amount = '15.00',
    String? merchant = 'RESTORAN CONTOH',
    TransactionType type = TransactionType.withdraw,
    int? postTime,
    String? key = 'k1',
  }) async => (await pending.capture(
    CaptureInput(
      parsed: parsed(amount, merchant, type: type),
      format: CaptureFormat.known,
      rawText: qrText,
      sourcePackage: maybank,
      postTime: postTime ?? P,
      notificationKey: key,
      counterpartyKey: CounterpartyKey.of(merchant),
      counterpartyClass: CounterpartyClass.business,
      ownTransfer: false,
    ),
  ))!;

  Future<List<PendingPaymentRow>> cards() =>
      db.select(db.pendingPayments).get();
  Future<List<PaymentRow>> saved() => db.select(db.payments).get();
  Future<List<DroppedNotificationRow>> drops() =>
      db.select(db.droppedNotifications).get();
  Future<List<String>> visible() async => [
    for (final p in await checks.watchVisible().first) p.id,
  ];

  Future<void> endWindow() async {
    checks.flushHold();
    await checks.idle;
  }

  Future<void> addPayment({String amount = '15.00', int? postTime}) => db
      .into(db.payments)
      .insert(
        PaymentsCompanion.insert(
          id: 'old',
          amount: d(amount),
          type: 'spent',
          counterpartyName: const Value('RESTORAN CONTOH'),
          paidAt: postTime ?? P,
          source: 'notification',
          sourcePackage: const Value(maybank),
          dedupKey: 'other',
          createdAt: T,
          updatedAt: T,
        ),
      );

  group('ported from Koban', () {
    test(
      'TC-CHK-01 a held save commits after the hold and the card becomes a dirty payment',
      () async {
        useChecks(timerHold);
        final id = await card();
        final key = (await cards()).single.dedupKey;
        final seen = <List<String>>[];
        final sub = checks.watchVisible().listen(
          (l) => seen.add([for (final p in l) p.id]),
        );
        addTearDown(sub.cancel);
        await pumpEventQueue();

        checks.hold(id, save: true, categoryId: 'food');
        final committed = checks.results.first;
        final cardsNow = cards();
        final savedNow = saved();
        final visibleNow = visible();
        expect((await cardsNow).length, 1);
        expect(await savedNow, isEmpty);
        expect(await visibleNow, <String>[]);
        expect(results, isEmpty);

        expect(
          await committed.timeout(const Duration(seconds: 30)),
          ConfirmResult.saved,
        );
        await checks.idle;
        await pumpEventQueue();
        final e = (await saved()).single;
        expect(e.amount, d('15.00'));
        expect(e.counterpartyName, 'RESTORAN CONTOH');
        expect(e.counterpartyKey, 'restoran contoh');
        expect(e.categoryId, 'food');
        expect(e.edited, isFalse);
        expect(e.dedupKey, key);
        expect(e.notificationKey, 'k1');
        // BR-CHK-08: the post time is the payment time.
        expect(e.paidAt, P);
        expect(e.createdAt, T);
        expect(e.source, 'notification');
        expect(e.type, 'spent');
        expect(e.syncState, 'dirty');
        expect(await countRows(db, 'sync_outbox'), 1);
        expect(await cards(), isEmpty);
        expect(results, [ConfirmResult.saved]);
        expect(seen.first, [id]);
        expect(seen.skip(1), isNotEmpty);
        expect(seen.skip(1), everyElement(isEmpty));
      },
    );

    test(
      'TC-CHK-02 undo inside the window brings the card back and writes nothing',
      () async {
        final id = await card();
        checks.hold(id, save: true);
        expect(await visible(), <String>[]);

        expect(checks.undo(), true);
        expect(await visible(), [id]);
        expect(checks.undo(), false);

        await endWindow();
        expect(await saved(), isEmpty);
        expect((await cards()).single.id, id);
        expect(results, isEmpty);
      },
    );

    test('a swipe of another card commits the first at once', () async {
      final a = await card();
      final b = await card(
        amount: '8.50',
        merchant: 'Kedai Contoh',
        key: 'k2',
        postTime: P - 600000,
      );
      checks.hold(a, save: true);
      checks.hold(b, save: true);
      await checks.idle;

      expect([for (final e in await saved()) e.amount], [d('15.00')]);
      expect([for (final c in await cards()) c.id], [b]);
      expect(await visible(), <String>[]);
      expect(results, [ConfirmResult.saved]);

      await endWindow();
      expect((await saved()).length, 2);
      expect(await cards(), isEmpty);
    });

    test('a second swipe of the same card only changes the choice', () async {
      final id = await card();
      checks.hold(id, save: true);
      checks.hold(id, save: false);
      await checks.idle;
      expect((await cards()).length, 1);
      expect(await visible(), <String>[]);

      await endWindow();
      expect(await saved(), isEmpty);
      expect((await drops()).length, 1);
      expect(await cards(), isEmpty);
      expect(results, [ConfirmResult.dropped]);
    });

    test(
      'TC-CHK-03 flush (app to background) commits the hold at once',
      () async {
        final id = await card();
        checks.hold(id, save: true);
        checks.flushHold();
        await checks.idle;
        expect((await saved()).length, 1);
        expect(await cards(), isEmpty);
        expect(results, [ConfirmResult.saved]);

        await endWindow();
        expect((await saved()).length, 1);
        expect(results, [ConfirmResult.saved]);
        expect(checks.undo(), false);
      },
    );

    test(
      'Not a payment writes a drop marker so the same notification does not come back',
      () async {
        final id = await card();
        final key = (await cards()).single.dedupKey;
        checks.hold(id, save: false);
        checks.flushHold();
        await checks.idle;

        final drop = (await drops()).single;
        expect(drop.dedupKey, key);
        expect(drop.notificationKey, 'k1@$P');
        expect(drop.droppedAt, T);
        expect(await cards(), isEmpty);
        expect(await saved(), isEmpty);
        expect(results, [ConfirmResult.dropped]);

        expect(
          await pending.capture(
            _input(parsed('15.00', 'RESTORAN CONTOH'), P, 'k1'),
          ),
          isNull,
        );
        // Touch 'n Go uses one key for every payment: another payment with the key still comes.
        expect(
          await pending.capture(
            _input(parsed('8.50', 'RESTORAN CONTOH'), P + 60000, 'k1'),
          ),
          isNotNull,
        );
      },
    );

    test(
      'a card that a payment already covers is removed and reports already saved',
      () async {
        final id = await card();
        await addPayment();
        checks.hold(id, save: true);
        checks.flushHold();
        await checks.idle;

        expect([for (final e in await saved()) e.id], ['old']);
        expect(await cards(), isEmpty);
        expect(results, [ConfirmResult.alreadySaved]);
        expect(await visible(), <String>[]);
      },
    );

    test('an edited card saves as edited with the new values', () async {
      final id = await card();
      final before = (await pending.byId(id))!;
      await checks.update(
        before.copyWith(
          amount: d('15.5'),
          merchant: 'Kedai Contoh',
          categoryId: 'food',
        ),
      );

      final after = (await pending.byId(id))!;
      expect(after.edited, true);
      expect(
        after.dedupKey,
        DedupKeyGenerator.generate(
          packageName: maybank,
          amount: d('15.50'),
          merchant: 'Kedai Contoh',
          postTime: P,
        ),
      );
      expect(after.dedupKey, isNot(before.dedupKey));
      final rawAmount = await db
          .customSelect('SELECT amount FROM pending_payments')
          .getSingle();
      expect(rawAmount.read<String>('amount'), '15.50');

      checks.hold(id, save: true);
      checks.flushHold();
      await checks.idle;
      final e = (await saved()).single;
      expect(e.edited, isTrue);
      expect(e.counterpartyName, 'Kedai Contoh');
      expect(e.counterpartyKey, 'kedai contoh');
      expect(e.categoryId, 'food');
      expect(e.amount, d('15.50'));
    });

    test(
      'a forced card keeps its key on edit and saves next to an equal payment',
      () async {
        await pending.forceCapture(
          _input(parsed('15.00', 'RESTORAN CONTOH'), P, null),
        );
        await addPayment();
        final forced = (await pending.waiting()).single;
        expect(forced.dedupKey, startsWith('forced:'));

        await checks.update(forced.copyWith(merchant: 'Kedai Contoh'));
        final after = (await pending.byId(forced.id))!;
        expect(after.dedupKey, forced.dedupKey);
        expect(after.edited, true);

        checks.hold(forced.id, save: true);
        checks.flushHold();
        await checks.idle;
        expect((await saved()).length, 2);
        expect(await cards(), isEmpty);
        expect(results, [ConfirmResult.saved]);
      },
    );
  });

  group('BoLui', () {
    test(
      'TC-CHK-06 an amount edited to match a saved payment reports already saved; no second row',
      () async {
        await addPayment(amount: '20.00', postTime: P + 60000);
        final id = await card(key: 'kx');
        final c = (await pending.byId(id))!;
        await checks.update(c.copyWith(amount: d('20.00')));
        checks.hold(id, save: true);
        checks.flushHold();
        await checks.idle;
        expect(results, [ConfirmResult.alreadySaved]);
        expect((await saved()).length, 1);
      },
    );

    test('Save all holds every card under one Undo (BR-CHK-06)', () async {
      final a = await card();
      final b = await card(
        amount: '8.00',
        merchant: 'KOPI',
        key: 'k2',
        postTime: P - 3600000,
      );
      checks.holdAll([a, b], save: true, categories: {a: 'food', b: 'food'});
      expect(await visible(), <String>[]);
      expect(checks.undo(), isTrue);
      expect((await visible()).toSet(), {a, b});
      checks.holdAll([a, b], save: true, categories: {a: 'food', b: 'food'});
      await endWindow();
      expect((await saved()).map((p) => p.categoryId), ['food', 'food']);
      expect(results, [ConfirmResult.saved, ConfirmResult.saved]);
    });

    test('the card category wins over the picked one', () async {
      final id = await card();
      await checks.update(
        (await pending.byId(id))!.copyWith(categoryId: 'groceries'),
      );
      checks.hold(id, save: true, categoryId: 'food');
      await endWindow();
      expect((await saved()).single.categoryId, 'groceries');
    });
  });

  group('isSure (BR-CHK-05) and Save all (BR-CHK-06)', () {
    WaitingPayment w({
      bool unclear = false,
      CaptureFormat format = CaptureFormat.known,
      String text = qrText,
      String? merchant = 'RESTORAN CONTOH',
    }) => WaitingPayment(
      id: 'w',
      amount: d('1.00'),
      merchant: merchant,
      type: paymentTypeOf(TransactionType.withdraw),
      sourcePackage: maybank,
      rawNotificationText: text,
      postTime: P,
      dedupKey: 'x',
      format: format,
      createdAt: T,
      directionUnclear: unclear,
    );

    test('a card is sure only with every condition', () {
      expect(isSure(w(), pickedCategoryId: 'food'), isTrue);
      expect(isSure(w(unclear: true), pickedCategoryId: 'food'), isFalse);
      expect(
        isSure(w(format: CaptureFormat.unknown), pickedCategoryId: 'food'),
        isFalse,
      );
      expect(
        isSure(w(text: 'RM20.00 has been reloaded'), pickedCategoryId: 'food'),
        isFalse,
      );
      expect(isSure(w(merchant: '  '), pickedCategoryId: 'food'), isFalse);
      // An AI chip alone is no picked category.
      expect(isSure(w(), pickedCategoryId: null), isFalse);
    });

    test(
      'TC-CHK-05 Save all: 3 sure cards yes; one with only an AI chip no',
      () {
        expect(canSaveAll([true, true, true]), isTrue);
        expect(canSaveAll([true, false, true]), isFalse);
        expect(canSaveAll([true]), isFalse, reason: 'needs 2 or more cards');
      },
    );

    test('TC-CHK-04 a direction-unclear card cannot be saved', () {
      expect(canSave(w(unclear: true)), isFalse);
      expect(canSave(w()), isTrue);
    });
  });
}

CaptureInput _input(ParsedExpense p, int postTime, String? key) => CaptureInput(
  parsed: p,
  format: CaptureFormat.known,
  rawText: qrText,
  sourcePackage: maybank,
  postTime: postTime,
  notificationKey: key,
  counterpartyKey: CounterpartyKey.of(p.merchant),
  counterpartyClass: CounterpartyClass.business,
  ownTransfer: false,
);
