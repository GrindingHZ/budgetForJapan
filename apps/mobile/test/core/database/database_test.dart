import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/default_categories.dart';
import 'package:bolui/core/database/open_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/database/sync_entities.dart';
import 'package:bolui/core/utils/clock.dart';

import '../../support/test_db.dart';

const tables12_4 = [
  'payments',
  'pending_payments',
  'dropped_notifications',
  'categories',
  'plan_targets',
  'my_accounts',
  'counterparty_overrides',
  'suggestion_cache',
  'suggestion_lookup_queue',
  'sync_outbox',
  'sync_state',
  // ADR 0025.
  'capture_templates',
  'promo_channels',
  'template_feedback',
];

void main() {
  group('schema (12.4)', () {
    late AppDatabase db;
    setUp(() => db = memoryDb());
    tearDown(() => db.close());

    test('version 4 has every table of 12.4', () async {
      expect(db.schemaVersion, 4);
      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      expect(
        rows.map((r) => r.read<String>('name')).toSet(),
        tables12_4.toSet(),
      );
    });

    test('payments has the unique dedup key and the memory index', () async {
      final idx = await db.customSelect("PRAGMA index_list('payments')").get();
      final byName = {
        for (final r in idx) r.read<String>('name'): r.read<int>('unique'),
      };
      expect(byName['idx_payments_dedupKey'], 1);
      expect(byName.containsKey('idx_payments_memory'), isTrue);
      final cols = await db
          .customSelect("PRAGMA index_info('idx_payments_memory')")
          .get();
      expect(cols.map((r) => r.read<String>('name')), [
        'counterpartyKey',
        'type',
        'paidAt',
      ]);
    });

    test(
      'the 9 default categories of spec 5.1 are seeded with their colours',
      () async {
        final rows = await db.allCategories().get();
        expect(rows.map((r) => r.id), defaultCategories.map((c) => c.id));
        final food = rows.firstWhere((r) => r.id == 'food');
        expect(
          (
            food.name,
            food.type,
            food.bucket,
            food.colorHex,
            food.canonicalId,
            food.isDefault,
          ),
          ('Food', 'spent', 'wants', '#E5483B', 'food', true),
        );
        final refund = rows.firstWhere((r) => r.id == 'refund');
        expect(
          (refund.type, refund.bucket, refund.countsAsIncome),
          ('received', null, false),
        );
        final income = rows.firstWhere((r) => r.id == 'income');
        expect(income.countsAsIncome, isTrue);
        // Seeded as synced with updatedAt 0: the account's copy wins at the first pull.
        expect(
          rows.every((r) => r.syncState == 'synced' && r.updatedAt == 0),
          isTrue,
        );
        expect(await countRows(db, 'sync_outbox'), 0);
      },
    );

    test(
      'BR-CAT-02 every Spent category has a bucket, no Received one has',
      () async {
        for (final c in defaultCategories) {
          expect(
            c.type == 'spent' ? c.bucket != null : c.bucket == null,
            isTrue,
            reason: c.id,
          );
        }
      },
    );

    test('the plan targets row is 50/30/20 (BR-BUD-07)', () async {
      final plan = await db.select(db.planTargets).getSingle();
      expect(
        (plan.id, plan.needsPct, plan.wantsPct, plan.savingsPct),
        ('plan', 50, 30, 20),
      );
    });

    test('MoneyConverter stores TEXT with 2 decimals', () async {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: 'p',
              amount: Decimal.parse('12.5'),
              type: 'spent',
              paidAt: 0,
              source: 'manual',
              dedupKey: 'manual:p',
              createdAt: 0,
              updatedAt: 0,
            ),
          );
      final raw = await db
          .customSelect('SELECT amount, typeof(amount) AS t FROM payments')
          .getSingle();
      expect(
        (raw.read<String>('amount'), raw.read<String>('t')),
        ('12.50', 'text'),
      );
      expect(
        (await db.paymentById('p').getSingle()).amount,
        Decimal.parse('12.50'),
      );
    });
  });

  group('connection (TR-CAP-01)', () {
    test('a file database opens with WAL and busy_timeout 5000', () async {
      final dir = Directory.systemTemp.createTempSync('bolui_db');
      final db = AppDatabase(
        NativeDatabase(File('${dir.path}/s.db'), setup: configureConnection),
      );
      try {
        final mode = await db.customSelect('PRAGMA journal_mode').getSingle();
        final busy = await db.customSelect('PRAGMA busy_timeout').getSingle();
        expect(mode.data.values.single, 'wal');
        expect(busy.data.values.single, 5000);
      } finally {
        await db.close();
        dir.deleteSync(recursive: true);
      }
    });

    test('opening a database file again keeps rows and seeds once', () async {
      final dir = Directory.systemTemp.createTempSync('bolui_db');
      final file = File('${dir.path}/s.db');
      try {
        var db = AppDatabase(NativeDatabase(file, setup: configureConnection));
        await db.customStatement(
          "INSERT INTO sync_state (\"key\", value) VALUES ('deviceId', 'd1')",
        );
        await db.close();
        db = AppDatabase(NativeDatabase(file, setup: configureConnection));
        final v = await db.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.single, 4);
        expect(await countRows(db, 'categories'), defaultCategories.length);
        expect(await countRows(db, 'sync_state'), 1);
        await db.close();
      } finally {
        dir.deleteSync(recursive: true);
      }
    });
  });

  group('OutboxWriter (TR-SYN-01)', () {
    late AppDatabase db;
    late FixedClock clock;
    late OutboxWriter outbox;

    setUp(() {
      db = memoryDb();
      clock = FixedClock(DateTime.utc(2026, 11, 30, 4, 12, 9, 120));
      outbox = OutboxWriter(db, clock);
    });
    tearDown(() => db.close());

    PaymentRow payment({
      String id = 'p1',
      String amount = '12.50',
      int? deletedAt,
    }) => PaymentRow(
      id: id,
      amount: Decimal.parse(amount),
      currency: 'MYR',
      type: 'spent',
      ownTransfer: false,
      counterpartyName: 'Jaya Grocer',
      counterpartyKey: 'jaya grocer',
      counterpartyClass: 'business',
      categoryId: 'groceries',
      paidAt: DateTime.utc(2026, 11, 30, 4, 10, 55).millisecondsSinceEpoch,
      source: 'notification',
      sourcePackage: 'com.maybank2u.life',
      rawNotificationText: 'You have SPENT RM 12.50 AT JAYA GROCER',
      dedupKey: '9f2c',
      captureFormat: 'known',
      edited: false,
      hiddenFromLeaderboards: false,
      createdAt: 1,
      updatedAt: 1,
      deletedAt: deletedAt,
      syncState: 'synced',
    );

    test(
      'a write sets updatedAt and dirty and adds the spec 12.6 change',
      () async {
        await outbox.savePayment(payment());
        final row = await db.paymentById('p1').getSingle();
        expect(row.updatedAt, clock.nowMs());
        expect(row.syncState, SyncStates.dirty);
        final out = await db.select(db.syncOutbox).getSingle();
        expect(
          (out.entity, out.entityId, out.op, out.attempts),
          ('payment', 'p1', 'upsert', 0),
        );
        expect(jsonDecode(out.payloadJson), {
          'entity': 'payment',
          'op': 'upsert',
          'id': 'p1',
          'updatedAt': '2026-11-30T04:12:09.120Z',
          'data': {
            'amount': '12.50',
            'currency': 'MYR',
            'type': 'spent',
            'ownTransfer': false,
            'counterpartyName': 'Jaya Grocer',
            'counterpartyKey': 'jaya grocer',
            'counterpartyClass': 'business',
            'categoryId': 'groceries',
            'note': null,
            'paidAt': '2026-11-30T04:10:55.000Z',
            'source': 'notification',
            'sourcePackage': 'com.maybank2u.life',
            'rawNotificationText': 'You have SPENT RM 12.50 AT JAYA GROCER',
            'dedupKey': '9f2c',
            'captureFormat': 'known',
            'edited': false,
            'hiddenFromLeaderboards': false,
          },
        });
      },
    );

    test(
      'one outbox row per entity and id: a new change replaces the old one',
      () async {
        await outbox.savePayment(payment());
        final first = await db.select(db.syncOutbox).getSingle();
        clock.advance(const Duration(seconds: 1));
        await outbox.savePayment(payment(amount: '13.00'));
        final rows = await db.select(db.syncOutbox).get();
        expect(rows, hasLength(1));
        expect(rows.single.seq, greaterThan(first.seq));
        expect(
          (jsonDecode(rows.single.payloadJson) as Map)['data']['amount'],
          '13.00',
        );
      },
    );

    test('a soft delete is an op delete (TR-SYN-06)', () async {
      await outbox.savePayment(payment(deletedAt: 5));
      expect((await db.select(db.syncOutbox).getSingle()).op, 'delete');
    });

    test('the row and the outbox row are one transaction', () async {
      await db.customStatement('DROP TABLE sync_outbox');
      await expectLater(outbox.savePayment(payment()), throwsA(anything));
      expect(await countRows(db, 'payments'), 0);
    });

    test('each synced entity has its wire name', () async {
      await outbox.saveCategory(
        (await db.categoryById('food').getSingle()).copyWith(name: 'Makan'),
      );
      await outbox.savePlanTargets(
        (await db.select(db.planTargets).getSingle()).copyWith(needsPct: 60),
      );
      await outbox.saveMyAccount(
        const MyAccountRow(
          id: 'a',
          counterpartyKey: 'tng ewallet',
          label: 'TNG EWALLET',
          updatedAt: 0,
          syncState: 'dirty',
        ),
      );
      await outbox.saveCounterpartyOverride(
        const CounterpartyOverrideRow(
          counterpartyKey: 'ah seng',
          counterpartyClass: 'business',
          updatedAt: 0,
          syncState: 'dirty',
        ),
      );
      final rows = await (db.select(
        db.syncOutbox,
      )..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();
      expect(rows.map((r) => (r.entity, r.entityId)), [
        ('category', 'food'),
        ('plan_targets', 'plan'),
        ('my_account', 'a'),
        ('counterparty_override', 'ah seng'),
      ]);
      expect((jsonDecode(rows.last.payloadJson) as Map)['data'], {
        'counterpartyKey': 'ah seng',
        'class': 'business',
      });
      expect((await db.categoryById('food').getSingle()).syncState, 'dirty');
    });
  });

  group('version 1 → 2: fewer default categories (ADR 0022)', () {
    late Directory dir;
    late File file;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('bolui_db');
      file = File('${dir.path}/s.db');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    AppDatabase open() =>
        AppDatabase(NativeDatabase(file, setup: configureConnection));

    PaymentRow payment(String id, String type, String? categoryId) =>
        PaymentRow(
          id: id,
          amount: Decimal.parse('10.00'),
          currency: 'MYR',
          type: type,
          ownTransfer: false,
          counterpartyName: 'Manna Dossirak',
          counterpartyKey: 'manna dossirak',
          counterpartyClass: 'business',
          categoryId: categoryId,
          paidAt: 1,
          source: 'manual',
          dedupKey: 'manual:$id',
          captureFormat: 'known',
          edited: false,
          hiddenFromLeaderboards: false,
          createdAt: 1,
          updatedAt: 5,
          syncState: 'synced',
        );

    CategoryRow category(
      String id,
      String name,
      String type, {
      String? bucket,
      String? canonicalId,
      bool isDefault = true,
    }) => CategoryRow(
      id: id,
      name: name,
      type: type,
      bucket: bucket,
      countsAsIncome: type == 'received',
      canonicalId: canonicalId ?? (isDefault ? id : null),
      colorHex: '#546E7A',
      isDefault: isDefault,
      archived: false,
      sortOrder: 20,
      updatedAt: 0,
      syncState: 'synced',
    );

    /// A version 1 file as the old app left it.
    Future<void> writeVersion1() async {
      final db = open();
      final outbox = OutboxWriter(db, FixedClock(DateTime.utc(2026, 12, 1)));
      await db.customStatement("DELETE FROM categories WHERE id = 'income'");
      await db.batch((b) {
        b.insertAll(db.categories, [
          category('salary', 'Gaji', 'received'),
          category('housing', 'Rent & Housing', 'spent', bucket: 'needs'),
          category('repayment', 'Repayment from people', 'received'),
          category(
            'c1',
            'Movies',
            'spent',
            bucket: 'wants',
            canonicalId: 'entertainment',
            isDefault: false,
          ),
        ]);
        b.insertAll(db.payments, [
          payment('p-salary', 'received', 'salary'),
          payment('p-housing', 'spent', 'housing'),
          payment('p-groceries', 'spent', 'groceries'),
          payment('p-none', 'spent', null),
        ]);
      });
      await db.customStatement(
        "UPDATE categories SET name = CASE id WHEN 'food' THEN 'Food & Dining' "
        "WHEN 'bills' THEN 'My Bills' WHEN 'refund' THEN 'Refund' END "
        "WHERE id IN ('food', 'bills', 'refund')",
      );
      // Not pushed yet: a payment, a rename of a retired default, a default edit.
      await outbox.savePayment(payment('p-gift', 'received', 'gift_in'));
      await outbox.saveCategory(
        (await db.categoryById('salary').getSingle()).copyWith(name: 'Pay'),
      );
      await outbox.saveCategory(
        (await db.categoryById('food').getSingle()).copyWith(
          bucket: const Value('needs'),
        ),
      );
      await db.customStatement(
        'INSERT INTO pending_payments (id, amount, currency, transactionType, '
        'sourcePackage, rawNotificationText, notificationPostTime, dedupKey, format, '
        'categoryId, createdAt, categoryHint) VALUES (\'w1\', \'5.00\', \'MYR\', '
        "'spent', 'my.com.tngdigital.ewallet', 'x', 1, 'd-w1', 'known', "
        "'transfer_out', 1, 'health')",
      );
      await db.customStatement(
        'INSERT INTO suggestion_cache (counterpartyKey, type, crowdJson, '
        "fetchedAt) VALUES ('kedai', 'spent', '{\"pickedCanonicalId\":\"entertainment\",\"voters\":6,\"chips\":[]}', 1)",
      );
      await db.customStatement('PRAGMA user_version = 1');
      await db.close();
    }

    test('remaps every stored id and keeps synced rows synced', () async {
      await writeVersion1();
      final db = open();
      try {
        final v = await db.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.single, 4);

        final pays = {
          for (final p in await db.select(db.payments).get()) p.id: p,
        };
        expect(pays['p-salary']!.categoryId, 'income');
        expect(pays['p-housing']!.categoryId, 'bills');
        expect(pays['p-groceries']!.categoryId, 'groceries');
        expect(pays['p-none']!.categoryId, isNull);
        expect(pays['p-gift']!.categoryId, 'income');
        // The server makes the same change; nothing new to push.
        expect(
          (pays['p-salary']!.updatedAt, pays['p-salary']!.syncState),
          (5, 'synced'),
        );

        final cats = await db.allCategories().get();
        expect(
          [
            for (final c in cats)
              if (c.isDefault) (c.id, c.name),
          ],
          [
            ('food', 'Food'),
            ('groceries', 'Groceries'),
            ('transport', 'Transport'),
            ('bills', 'My Bills'),
            ('shopping', 'Shopping'),
            ('savings', 'Savings'),
            ('other', 'Other'),
            ('income', 'Income'),
            ('refund', 'Refunds'),
          ],
        );
        expect(cats.firstWhere((c) => c.id == 'c1').canonicalId, 'shopping');

        final waiting = await db.select(db.pendingPayments).getSingle();
        expect((waiting.categoryId, waiting.categoryHint), ('other', 'bills'));
        expect(await countRows(db, 'suggestion_cache'), 0);

        final outbox = {
          for (final r in await db.select(db.syncOutbox).get())
            r.entityId: (jsonDecode(r.payloadJson) as Map)['data'] as Map,
        };
        expect(outbox.keys.toSet(), {'p-gift', 'food'});
        expect(outbox['p-gift']!['categoryId'], 'income');
        expect(
          (outbox['food']!['name'], outbox['food']!['bucket']),
          ('Food', 'needs'),
        );
      } finally {
        await db.close();
      }
    });
  });

  group('version 2 → 3: AI reading columns (ADR 0024)', () {
    late Directory dir;
    late File file;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('bolui_db');
      file = File('${dir.path}/s.db');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    AppDatabase open() =>
        AppDatabase(NativeDatabase(file, setup: configureConnection));

    const aiColumns = [
      'notificationTitle',
      'aiStatus',
      'aiAttempts',
      'aiNextAttemptAt',
      'aiIsPayment',
      'aiType',
      'aiAmountSen',
      'aiCurrency',
      'aiCounterparty',
      'aiCounterpartyKind',
      'aiCategoryId',
      'aiConfidence',
    ];

    Future<Set<String>> columns(AppDatabase db, String table) async => {
      for (final r in await db.customSelect('PRAGMA table_info($table)').get())
        r.read<String>('name'),
    };

    /// A version 2 file as the old app left it: a waiting card and a cached
    /// crowd + AI answer.
    Future<void> writeVersion2() async {
      final db = open();
      for (final c in aiColumns) {
        await db.customStatement('ALTER TABLE pending_payments DROP COLUMN $c');
      }
      await db.customStatement('DROP TABLE suggestion_cache');
      await db.customStatement(
        'CREATE TABLE suggestion_cache (counterpartyKey TEXT NOT NULL, '
        'type TEXT NOT NULL, crowdJson TEXT, aiCategoryId TEXT, '
        'aiConfidence REAL, fetchedAt INTEGER NOT NULL, '
        'PRIMARY KEY (counterpartyKey, type))',
      );
      await db.customStatement(
        'INSERT INTO pending_payments (id, amount, currency, transactionType, '
        'sourcePackage, rawNotificationText, notificationPostTime, dedupKey, '
        "format, createdAt) VALUES ('w1', '5.00', 'MYR', 'spent', "
        "'my.com.tngdigital.ewallet', 'x', 1, 'd-w1', 'known', 1)",
      );
      await db.customStatement(
        'INSERT INTO suggestion_cache (counterpartyKey, type, aiCategoryId, '
        "aiConfidence, fetchedAt) VALUES ('kedai', 'spent', 'food', 0.9, 1)",
      );
      await db.customStatement('PRAGMA user_version = 2');
      await db.close();
    }

    test(
      'adds the columns; an old card is never sent; the cache is emptied',
      () async {
        await writeVersion2();
        final db = open();
        try {
          final v = await db.customSelect('PRAGMA user_version').getSingle();
          expect(v.data.values.single, 4);
          expect(await columns(db, 'pending_payments'), containsAll(aiColumns));
          expect(await columns(db, 'suggestion_cache'), {
            'counterpartyKey',
            'type',
            'crowdJson',
            'fetchedAt',
          });
          expect(await countRows(db, 'suggestion_cache'), 0);
          final w = await db.select(db.pendingPayments).getSingle();
          expect(
            (w.aiStatus, w.aiAttempts, w.aiNextAttemptAt, w.aiConfidence),
            ('skipped', 0, 0, null),
          );
        } finally {
          await db.close();
        }
      },
    );

    test('a half-run step runs again without an error', () async {
      await writeVersion2();
      await open().close();
      final db = open();
      await db.customStatement('PRAGMA user_version = 2');
      await db.close();
      final again = open();
      try {
        final v = await again.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.single, 4);
        expect(await countRows(again, 'pending_payments'), 1);
      } finally {
        await again.close();
      }
    });
  });

  group('version 3 → 4: learned templates (ADR 0025)', () {
    late Directory dir;
    late File file;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('bolui_db');
      file = File('${dir.path}/s.db');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    AppDatabase open() =>
        AppDatabase(NativeDatabase(file, setup: configureConnection));

    const newTables = [
      'capture_templates',
      'promo_channels',
      'template_feedback',
    ];

    Future<Set<String>> tables(AppDatabase db) async => {
      for (final r
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table'",
              )
              .get())
        r.read<String>('name'),
    };

    /// A version 3 file as the old app left it, with a waiting card.
    Future<void> writeVersion3() async {
      final db = open();
      for (final c in const ['channel', 'templateId']) {
        await db.customStatement('ALTER TABLE pending_payments DROP COLUMN $c');
      }
      for (final t in newTables) {
        await db.customStatement('DROP TABLE $t');
      }
      await db.customStatement(
        'INSERT INTO pending_payments (id, amount, currency, transactionType, '
        'sourcePackage, rawNotificationText, notificationPostTime, dedupKey, '
        "format, createdAt) VALUES ('w1', '5.00', 'MYR', 'spent', "
        "'my.com.tngdigital.ewallet', 'x', 1, 'd-w1', 'known', 1)",
      );
      await db.customStatement('PRAGMA user_version = 3');
      await db.close();
    }

    test('adds the tables and the card columns; the card stays', () async {
      await writeVersion3();
      final db = open();
      try {
        final v = await db.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.single, 4);
        expect(await tables(db), containsAll(newTables));
        final w = await db.select(db.pendingPayments).getSingle();
        expect((w.id, w.channel, w.templateId), ('w1', null, null));
        await db
            .into(db.captureTemplates)
            .insert(
              CaptureTemplatesCompanion.insert(
                id: 't1',
                app: 'a',
                title: 'payment',
                body: 'you have paid {AMT} for {CP}.',
                isPayment: true,
                updatedAt: 1,
              ),
            );
        expect(await countRows(db, 'capture_templates'), 1);
      } finally {
        await db.close();
      }
    });

    test('a half-run step runs again without an error', () async {
      await writeVersion3();
      await open().close();
      final db = open();
      await db.customStatement('PRAGMA user_version = 3');
      await db.close();
      final again = open();
      try {
        final v = await again.customSelect('PRAGMA user_version').getSingle();
        expect(v.data.values.single, 4);
        expect(await countRows(again, 'pending_payments'), 1);
      } finally {
        await again.close();
      }
    });
  });
}
