import 'dart:convert';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/suggestions/data/datasources/local/suggestion_local_datasource.dart';
import 'package:bolui/features/suggestions/data/datasources/remote/suggestion_lookup_remote.dart';
import 'package:bolui/features/suggestions/data/services/lookup_gate.dart';
import 'package:bolui/features/suggestions/data/services/suggestion_lookup_service.dart';
import 'package:bolui/features/suggestions/domain/entities/suggestion_inputs.dart';
import 'package:bolui/features/suggestions/domain/repositories/suggestion_repositories.dart';

import '../../../support/harness.dart';
import '../../../support/http_spy.dart';
import '../../../support/seed.dart';
import '../../../support/test_db.dart';

const _day = Duration(days: 1);

int _ms(DateTime t) => t.millisecondsSinceEpoch;

Future<void> queue(AppDatabase db, String key, {String type = 'spent'}) => db
    .into(db.suggestionLookupQueue)
    .insert(
      SuggestionLookupQueueCompanion.insert(
        counterpartyKey: key,
        type: type,
        enqueuedAt: 1,
      ),
    );

Map<String, Object?> answer(
  String key, {
  String type = 'spent',
  Map<String, Object?>? crowd,
  Map<String, Object?>? ai,
}) => {'key': key, 'type': type, 'crowd': crowd, 'ai': ai};

void main() {
  late AppDatabase db;
  late FixedClock clock;

  setUp(() {
    db = memoryDb();
    clock = FixedClock(testNow);
  });
  tearDown(() => db.close());

  group('memory query (TR-SUG-02)', () {
    Future<List<MemoryRow>> memory(String key, PaymentType type) =>
        DriftSuggestionMemory(
          db,
        ).watch(key, type, _ms(testNow.subtract(_day * 90))).first;

    test(
      'TC-SUG-06 now − 89 d 23 h counts, now − 90 d 1 min does not',
      () async {
        await seedPayment(
          db,
          'in',
          name: 'Kopi',
          categoryId: 'food',
          paidAt: _ms(testNow.subtract(const Duration(days: 89, hours: 23))),
        );
        await seedPayment(
          db,
          'out',
          name: 'Kopi',
          categoryId: 'food',
          paidAt: _ms(testNow.subtract(const Duration(days: 90, minutes: 1))),
        );
        final rows = await memory('kopi', PaymentType.spent);
        expect(rows, hasLength(1));
        expect(rows.single.count, 1);
        expect(rows.single.categoryId, 'food');
      },
    );

    test(
      'TC-SUG-07 same name, Spent history only, card is Received → memory empty',
      () async {
        for (var i = 0; i < 3; i++) {
          await seedPayment(db, 'p$i', name: 'ALI BIN ABU', categoryId: 'food');
        }
        expect(await memory('ali bin abu', PaymentType.received), isEmpty);
        expect(
          (await memory('ali bin abu', PaymentType.spent)).single.count,
          3,
        );
      },
    );

    test(
      'TC-SUG-08 own transfers, deleted and uncategorized payments are not counted',
      () async {
        await seedPayment(db, 'a', name: 'TNG', categoryId: 'transfer_out');
        await seedPayment(
          db,
          'b',
          name: 'TNG',
          categoryId: 'transfer_out',
          ownTransfer: true,
        );
        await seedPayment(db, 'c', name: 'TNG', categoryId: null);
        await seedPayment(db, 'd', name: 'TNG', categoryId: 'transfer_out');
        await (db.update(db.payments)..where((t) => t.id.equals('d'))).write(
          const PaymentsCompanion(deletedAt: Value(5)),
        );
        final rows = await memory('tng', PaymentType.spent);
        expect(rows.single.count, 1);
      },
    );

    test('groups by category with the newest paidAt', () async {
      await seedPayment(
        db,
        'a',
        name: 'X',
        categoryId: 'food',
        paidAt: 100 + _ms(testNow.subtract(_day)),
      );
      await seedPayment(
        db,
        'b',
        name: 'X',
        categoryId: 'food',
        paidAt: 200 + _ms(testNow.subtract(_day)),
      );
      await seedPayment(db, 'c', name: 'X', categoryId: 'groceries');
      final rows = await memory('x', PaymentType.spent);
      final food = rows.firstWhere((r) => r.categoryId == 'food');
      expect(food.count, 2);
      expect(food.lastAt, 200 + _ms(testNow.subtract(_day)));
      expect(rows.firstWhere((r) => r.categoryId == 'groceries').count, 1);
    });

    test('TR-SUG-02 is one query on idx_payments_memory', () async {
      final plan = await db
          .customSelect(
            'EXPLAIN QUERY PLAN $memorySql',
            variables: [
              Variable.withString('k'),
              Variable.withString('spent'),
              Variable.withInt(0),
            ],
          )
          .get();
      final detail = plan.map((r) => r.data['detail'].toString()).join('\n');
      expect(detail, contains('idx_payments_memory'));
    });
  });

  group('lookups (TR-SUG-03, BR-KEY-03)', () {
    late HttpSpy spy;
    late DriftSuggestionCache cache;
    var signedIn = true;

    SuggestionLookupService service() => SuggestionLookupService(
      cache: cache,
      api: DioSuggestionLookupApi(spy.dio()),
      gate: CallbackLookupGate(
        signedIn: () async => signedIn,
        online: () async => true,
      ),
      clock: clock,
    );

    LookupCandidate card(String key, CounterpartyClass cls) => LookupCandidate(
      key: key,
      type: PaymentType.spent,
      counterpartyClass: cls,
    );

    setUp(() {
      signedIn = true;
      cache = DriftSuggestionCache(db);
      spy = HttpSpy(
        respond: (r) async {
          final items = (r.body! as Map)['items'] as List;
          return {
            'results': [
              for (final i in items)
                answer(
                  (i as Map)['key'] as String,
                  crowd: {
                    'pickedCanonicalId': 'food',
                    'voters': 6,
                    'chips': [
                      {'canonicalId': 'groceries', 'share': 0.33},
                    ],
                  },
                ),
            ],
          };
        },
      );
    });

    test(
      'TC-SUG-16 a person card: no lookup request leaves the phone',
      () async {
        await service().refresh(
          visible: [card('ali bin abu', CounterpartyClass.person)],
        );
        expect(spy.requests, isEmpty);
      },
    );

    test('TC-SUG-17 an unknown-class card: no lookup request', () async {
      await service().refresh(
        visible: [card('ah seng', CounterpartyClass.unknown)],
      );
      expect(spy.requests, isEmpty);
    });

    test(
      'a business card: one POST with only {key, type}; the answer is cached',
      () async {
        await service().refresh(
          visible: [
            card('jaya grocer', CounterpartyClass.business),
            card('siti binti ali', CounterpartyClass.person),
          ],
        );
        expect(spy.requests, hasLength(1));
        final r = spy.requests.single;
        expect(r.method, 'POST');
        expect(r.path, '/v1/suggestions/lookup');
        expect(r.body, {
          'items': [
            {'key': 'jaya grocer', 'type': 'spent'},
          ],
        });
        final cached = await cache
            .watch('jaya grocer', PaymentType.spent, 0)
            .first;
        expect(cached!.crowd!.pickedCanonicalId, 'food');
        expect(cached.crowd!.voters, 6);
        expect(cached.crowd!.chips.single.share, 0.33);
      },
    );

    test('BR-ACC-01 signed out: nothing is sent and the queue stays', () async {
      signedIn = false;
      await queue(db, 'jaya grocer');
      await service().refresh(
        visible: [card('kfc', CounterpartyClass.business)],
      );
      expect(spy.requests, isEmpty);
      expect(await countRows(db, 'suggestion_lookup_queue'), 1);
    });

    test(
      'the queue drains; a key cached in the last 7 days is not asked again',
      () async {
        await queue(db, 'jaya grocer');
        await queue(db, 'kfc');
        final s = service();
        await s.onResume();
        expect(spy.requests, hasLength(1));
        expect(
          ((spy.requests.single.body! as Map)['items'] as List),
          hasLength(2),
        );
        expect(await countRows(db, 'suggestion_lookup_queue'), 0);

        clock.advance(const Duration(days: 6, hours: 23));
        await s.refresh(visible: [card('kfc', CounterpartyClass.business)]);
        expect(spy.requests, hasLength(1));

        clock.advance(const Duration(hours: 2));
        await s.refresh(visible: [card('kfc', CounterpartyClass.business)]);
        expect(spy.requests, hasLength(2));
      },
    );

    test('a cached answer older than 7 days is not read', () async {
      await service().refresh(
        visible: [card('kfc', CounterpartyClass.business)],
      );
      final freshSince =
          _ms(clock.now().add(const Duration(days: 8))) -
          const Duration(days: 7).inMilliseconds;
      expect(
        await cache.watch('kfc', PaymentType.spent, freshSince).first,
        isNull,
      );
    });

    test('onResume with an empty queue sends nothing', () async {
      await service().onResume();
      expect(spy.requests, isEmpty);
    });

    test('TR-SUG-03 batches of at most 50', () async {
      for (var i = 0; i < 120; i++) {
        await queue(db, 'shop $i');
      }
      await service().refresh();
      expect(
        spy.requests.map((r) => ((r.body! as Map)['items'] as List).length),
        [50, 50, 20],
      );
      expect(await countRows(db, 'suggestion_cache'), 120);
    });

    test(
      'TC-SUG-15 an answer for a key that was not sent is dropped',
      () async {
        spy.respond = (_) async => {
          'results': [
            answer('kfc', ai: {'canonicalId': 'food', 'confidence': 0.9}),
            answer('not sent', ai: {'canonicalId': 'food', 'confidence': 0.9}),
          ],
        };
        await service().refresh(
          visible: [card('kfc', CounterpartyClass.business)],
        );
        expect(
          await cache.watch('not sent', PaymentType.spent, 0).first,
          isNull,
        );
        final kfc = await cache.watch('kfc', PaymentType.spent, 0).first;
        expect(kfc!.ai!.canonicalId, 'food');
        expect(kfc.ai!.confidence, 0.9);
      },
    );

    test('a failed request keeps the queue for the next try', () async {
      await queue(db, 'kfc');
      spy.respond = (_) async => throw StateError('offline');
      await service().onResume();
      expect(await countRows(db, 'suggestion_lookup_queue'), 1);
      expect(await countRows(db, 'suggestion_cache'), 0);
    });

    test(
      'a queued key the user marked "This is a person" is dropped, never sent',
      () async {
        await queue(db, 'pak ali');
        await db
            .into(db.counterpartyOverrides)
            .insert(
              CounterpartyOverridesCompanion.insert(
                counterpartyKey: 'pak ali',
                counterpartyClass: 'person',
                updatedAt: 1,
              ),
            );
        final s = SuggestionLookupService(
          cache: cache,
          api: DioSuggestionLookupApi(spy.dio()),
          gate: CallbackLookupGate(
            signedIn: () async => true,
            online: () async => true,
          ),
          clock: clock,
          overrides: CounterpartyOverrideRepositoryImpl(
            db,
            OutboxWriter(db, clock),
            clock: clock,
          ),
        );
        await s.onResume();
        expect(spy.requests, isEmpty);
        expect(await countRows(db, 'suggestion_lookup_queue'), 0);
      },
    );

    test('the crowd JSON round-trips through suggestion_cache', () async {
      await service().refresh(
        visible: [card('kfc', CounterpartyClass.business)],
      );
      final row = await db.select(db.suggestionCache).getSingle();
      expect(jsonDecode(row.crowdJson!), {
        'pickedCanonicalId': 'food',
        'voters': 6,
        'chips': [
          {'canonicalId': 'groceries', 'share': 0.33},
        ],
      });
      expect(row.fetchedAt, clock.nowMs());
    });
  });
}
