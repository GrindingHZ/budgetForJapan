import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:bolui/features/payments/domain/entities/payment.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/payments/domain/usecases/filter_payments.dart';

import '../../../support/test_db.dart';

Decimal d(String v) => Decimal.parse(v);

void main() {
  final now = DateTime.utc(2026, 11, 13, 4);
  final nowMs = now.millisecondsSinceEpoch;
  late AppDatabase db;
  late FixedClock clock;
  late PaymentRepositoryImpl repo;
  late CounterpartyOverrideRepositoryImpl overrides;

  setUp(() {
    db = memoryDb();
    clock = FixedClock(now);
    final outbox = OutboxWriter(db, clock);
    overrides = CounterpartyOverrideRepositoryImpl(db, outbox, clock: clock);
    repo = PaymentRepositoryImpl(
      db,
      outbox,
      clock: clock,
      ids: SequentialIdGenerator('pay-'),
      overrides: overrides,
    );
  });
  tearDown(() => db.close());

  Future<void> add(
    String id,
    String amount, {
    String type = 'spent',
    String merchant = '',
    String? key,
    int? paidAt,
    String? categoryId,
    bool deleted = false,
    bool ownTransfer = false,
  }) => db
      .into(db.payments)
      .insert(
        PaymentsCompanion.insert(
          id: id,
          amount: d(amount),
          type: type,
          counterpartyName: Value(merchant),
          counterpartyKey: Value(key ?? merchant.toLowerCase().trim()),
          paidAt: paidAt ?? nowMs,
          source: 'notification',
          dedupKey: id,
          createdAt: nowMs,
          updatedAt: 1,
          categoryId: Value(categoryId),
          deletedAt: Value(deleted ? nowMs : null),
          ownTransfer: Value(ownTransfer),
          syncState: const Value('synced'),
        ),
      );

  Future<Payment> row(String id) => repo.byId(id).then((e) => e!);
  Future<int> outboxRows() => countRows(db, 'sync_outbox');

  group('ported from Koban ExpenseRepository', () {
    test(
      'BR-CAT-06 a new category with Change all applies to the past payments of the counterparty in the same direction',
      () async {
        await add('w1', '5.00', merchant: 'Kedai Contoh');
        await add('w2', '6.00', merchant: 'Kedai Contoh');
        await add('r1', '7.00', type: 'received', merchant: 'Kedai Contoh');

        final undo = await repo.update(
          (await row('w1')).copyWith(categoryId: 'food'),
          applyToPast: true,
        );

        expect((await row('w1')).categoryId, 'food');
        expect((await row('w1')).edited, isTrue);
        expect((await row('w2')).categoryId, 'food');
        expect((await row('r1')).categoryId, isNull);
        expect(undo!.changed, 1);
      },
    );

    test(
      'a manual payment has the manual source and key (BR-CHK-08, TC-CHK-07)',
      () async {
        final id = await repo.addManual(
          ManualPaymentInput(
            amount: d('12.5'),
            type: PaymentType.spent,
            counterpartyName: '  ',
            paidAt: nowMs - 1000,
            note: ' x ',
          ),
        );
        final e = await row(id);
        expect(e.source, PaymentSource.manual);
        expect(e.dedupKey, 'manual:$id');
        expect(e.edited, isTrue);
        expect(e.currency, 'MYR');
        expect(e.counterpartyName, '');
        expect(e.note, 'x');
        expect(e.rawNotificationText, isNull);
        expect(e.amount, d('12.50'));
        expect(e.paidAt, nowMs - 1000);
        expect(e.createdAt, nowMs);
        expect(e.notificationKey, isNull);
        expect(e.hiddenFromLeaderboards, isFalse);
        expect(e.synced, isFalse);
        expect(await outboxRows(), 1);
      },
    );

    test('delete is a soft delete with Undo (TR-SYN-06)', () async {
      await add('a', '5.00');
      final undo = await repo.delete('a');
      expect(await repo.delete('missing'), isNull);
      expect((await row('a')).isDeleted, isTrue);
      expect(await repo.watchAll().first, isEmpty);
      final out = await db.select(db.syncOutbox).getSingle();
      expect(out.op, 'delete');
      await undo!.undo();
      expect((await row('a')).isDeleted, isFalse);
      expect((await db.select(db.syncOutbox).getSingle()).op, 'upsert');
    });
  });

  group('writes go through the outbox (TR-SYN-01)', () {
    test(
      'own transfer, hide from leaderboards and edits make the row dirty',
      () async {
        await add('a', '5.00', merchant: 'ALI');
        await repo.setOwnTransfer('a', true);
        await repo.setHiddenFromLeaderboards('a', true);
        final p = await row('a');
        expect(
          (p.ownTransfer, p.hiddenFromLeaderboards, p.synced),
          (true, true, false),
        );
        expect(p.updatedAt, nowMs);
        expect(await outboxRows(), 1);
        final data =
            (jsonDecode(
                      (await db.select(db.syncOutbox).getSingle()).payloadJson,
                    )
                    as Map)['data']
                as Map;
        expect(
          (data['ownTransfer'], data['hiddenFromLeaderboards']),
          (true, true),
        );
      },
    );

    test('an edit of the name gives a new key and class', () async {
      await add('a', '5.00', merchant: 'AH SENG');
      await repo.update(
        (await row('a')).copyWith(counterpartyName: 'RESTORAN AH SENG'),
      );
      final p = await row('a');
      expect(p.counterpartyKey, 'restoran ah seng');
      expect(p.counterpartyClass, CounterpartyClass.business);
    });

    test("an edit keeps the user's shop/person setting", () async {
      await overrides.set('ah seng', CounterpartyClass.person);
      await add('a', '5.00', merchant: 'X');
      await repo.update((await row('a')).copyWith(counterpartyName: 'AH SENG'));
      expect((await row('a')).counterpartyClass, CounterpartyClass.person);
    });
  });

  group('recategorise (BR-CAT-06, TC-SUG-21)', () {
    test(
      'Change all, then Undo: past payments changed, then restored',
      () async {
        await add('a', '5.00', merchant: 'ZUS', categoryId: 'other');
        await add('b', '6.00', merchant: 'ZUS');
        await add('c', '7.00', merchant: 'ZUS', categoryId: 'food');
        await add('del', '7.00', merchant: 'ZUS', deleted: true);
        expect(
          await repo.countPastForCounterparty(
            counterpartyKey: 'zus',
            type: PaymentType.spent,
            categoryId: 'food',
            excludeId: 'a',
          ),
          1,
        );
        final undo = await repo.recategorise('a', 'food', applyToPast: true);
        expect(undo.changed, 1);
        expect(
          [
            for (final id in ['a', 'b', 'c']) (await row(id)).categoryId,
          ],
          ['food', 'food', 'food'],
        );
        await undo.undo();
        expect(
          [
            for (final id in ['a', 'b', 'c']) (await row(id)).categoryId,
          ],
          ['other', null, 'food'],
        );
      },
    );

    test('Only this one changes one payment', () async {
      await add('a', '5.00', merchant: 'ZUS');
      await add('b', '6.00', merchant: 'ZUS');
      final undo = await repo.recategorise('a', 'food', applyToPast: false);
      expect(undo.changed, 0);
      expect((await row('b')).categoryId, isNull);
    });

    test('an empty counterparty key changes no other payment', () async {
      await add('a', '5.00');
      await add('b', '6.00');
      await repo.recategorise('a', 'food', applyToPast: true);
      expect((await row('b')).categoryId, isNull);
    });
  });

  group('reads', () {
    test('lists hide deleted payments and come newest first', () async {
      await add('old', '1.00', paidAt: nowMs - 1000);
      await add('new', '2.00', paidAt: nowMs);
      await add('gone', '3.00', deleted: true);
      expect((await repo.watchAll().first).map((p) => p.id), ['new', 'old']);
      expect((await repo.watchLatest(1).first).map((p) => p.id), ['new']);
      expect(
        (await repo.watchInRange(nowMs - 500, nowMs + 1).first).map(
          (p) => p.id,
        ),
        ['new'],
      );
    });

    test('most used categories per type', () async {
      await add('a', '1.00', categoryId: 'food');
      await add('b', '1.00', categoryId: 'food');
      await add('c', '1.00', categoryId: 'groceries');
      await add('r', '1.00', type: 'received', categoryId: 'salary');
      expect(await repo.watchMostUsedCategoryIds(PaymentType.spent, 3).first, [
        'food',
        'groceries',
      ]);
      expect(
        await repo.watchMostUsedCategoryIds(PaymentType.received, 3).first,
        ['salary'],
      );
    });
  });

  group('Activity filter', () {
    Payment p(
      String id,
      String name, {
      String? cat,
      String? note,
      String type = 'spent',
      bool own = false,
    }) => Payment(
      id: id,
      amount: d('10.00'),
      type: PaymentType.fromWire(type),
      counterpartyName: name,
      counterpartyKey: name.toLowerCase(),
      categoryId: cat,
      note: note,
      paidAt: 0,
      source: PaymentSource.manual,
      dedupKey: id,
      createdAt: 0,
      updatedAt: 0,
      ownTransfer: own,
    );

    test('search looks in the shop and the note, any case', () {
      final list = [
        p('a', 'Jaya Grocer'),
        p('b', 'ZUS', note: 'jaya trip'),
        p('c', 'Shell'),
      ];
      expect(
        filterPayments(
          list,
          const PaymentFilter(query: 'JAYA'),
        ).map((x) => x.id),
        ['a', 'b'],
      );
    });

    test('category and uncategorized filters', () {
      final list = [
        p('a', 'A', cat: 'food'),
        p('b', 'B'),
        p('c', 'C', cat: 'bills'),
      ];
      expect(
        filterPayments(
          list,
          const PaymentFilter(categoryId: 'food'),
        ).map((x) => x.id),
        ['a'],
      );
      expect(
        filterPayments(
          list,
          const PaymentFilter(uncategorized: true),
        ).map((x) => x.id),
        ['b'],
      );
    });

    test('totals leave own transfers out (BR-OWN-03)', () {
      final t = totalsOf([
        p('a', 'A'),
        p('b', 'B', type: 'received'),
        p('c', 'C', own: true),
      ]);
      expect((t.spent, t.received), (d('10.00'), d('10.00')));
    });
  });
}
