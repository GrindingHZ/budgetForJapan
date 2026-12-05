import 'dart:math';

import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/features/capture/data/repositories/my_accounts_repository_impl.dart';
import 'package:bolui/features/capture/data/repositories/pending_payment_repository_impl.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:bolui/features/settings/domain/dev_tools/dev_tools.dart';
import 'package:bolui/features/settings/domain/dev_tools/sample_year.dart';
import 'package:bolui/features/settings/domain/dev_tools/waiting_pool.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_sync_server.dart';
import '../../../support/seed.dart';
import '../../../support/sync_phone.dart';
import '../../../support/test_db.dart';

void main() {
  late FakeSyncServer server;
  late SyncPhone phone;

  setUp(() {
    server = FakeSyncServer();
    phone = SyncPhone(server, name: 'p');
  });
  tearDown(() => phone.close());

  group('Add 3–5 waiting payments', () {
    AddWaitingPayments build({
      required bool signedIn,
      required int seed,
      void Function()? onAi,
    }) {
      final outbox = OutboxWriter(phone.db, phone.clock);
      final overrides = CounterpartyOverrideRepositoryImpl(
        phone.db,
        outbox,
        clock: phone.clock,
      );
      return AddWaitingPayments(
        pending: PendingPaymentRepositoryImpl(
          phone.db,
          clock: phone.clock,
          ids: phone.ids,
          overrides: overrides,
        ),
        myAccounts: MyAccountsRepositoryImpl(
          phone.db,
          outbox,
          clock: phone.clock,
          ids: phone.ids,
        ),
        overrides: overrides,
        signedIn: () async => signedIn,
        readWithAi: () async => onAi?.call(),
        clock: phone.clock,
        random: Random(seed),
      );
    }

    test('makes 3–5 cards through the capture rules, posted lately', () async {
      var ai = 0;
      final added = await build(signedIn: true, seed: 7, onAi: () => ai++)();
      expect(added, inInclusiveRange(3, 5));
      final rows = await phone.db.select(phone.db.pendingPayments).get();
      expect(rows, hasLength(added));
      final texts = WaitingPool.all.map((n) => n.text).toSet();
      final now = phone.clock.nowMs();
      for (final r in rows) {
        expect(texts, contains(r.rawNotificationText));
        expect(r.merchant, isNotNull);
        expect(r.counterpartyKey, isNotEmpty);
        expect(r.notificationKey, isNotNull);
        expect(r.dedupKey, isNot(startsWith('forced:')));
        expect(r.notificationPostTime, lessThan(now));
        expect(
          r.notificationPostTime,
          greaterThan(now - const Duration(hours: 5).inMilliseconds),
        );
        // Signed in: the AI reads it next, like a real capture.
        expect(r.aiStatus, 'pending');
      }
      await Future<void>.delayed(Duration.zero);
      expect(ai, 1);
    });

    test('signed out the AI is skipped; repeats still add new cards', () async {
      final first = await build(signedIn: false, seed: 3)();
      // The same picks again: the duplicate checks turn them away and the
      // spares fill in.
      final second = await build(signedIn: false, seed: 3)();
      expect(first, inInclusiveRange(3, 5));
      expect(second, first);
      final rows = await phone.db.select(phone.db.pendingPayments).get();
      expect(rows, hasLength(first + second));
      expect(rows.map((r) => r.aiStatus).toSet(), {'skipped'});
    });
  });

  group('Fill 2026 with sample data', () {
    FillSampleYear build({required bool online}) => FillSampleYear(
      payments: PaymentRepositoryImpl(
        phone.db,
        phone.writer,
        clock: phone.clock,
        ids: phone.ids,
      ),
      store: phone.store,
      engine: phone.engine,
      online: () => online,
      clock: phone.clock,
      ids: phone.ids,
    );

    test('saves the year in batches through the outbox and syncs it', () async {
      final expected = SampleYear()
          .generate(nowMs: phone.clock.nowMs(), ids: phone.ids)
          .length;
      final events = <FillProgress>[];
      final result = await build(online: true)(onProgress: events.add);

      expect(result.added, expected);
      expect(result.synced, isTrue);
      expect(await countRows(phone.db, 'payments'), expected);
      expect(await phone.outboxCount(), 0);
      expect(phone.api.pushes, (expected / 200).ceil());

      final adding = events.where((e) => !e.syncing).toList();
      expect(adding.first.done, 0);
      expect(adding.last.done, expected);
      expect(adding, hasLength((expected / 200).ceil() + 1));
      final syncing = events.where((e) => e.syncing).toList();
      expect(syncing.first.done, 0);
      expect(syncing.last.done, expected);
      expect(events.every((e) => e.done <= e.total), isTrue);
    });

    test('refuses a second copy', () async {
      final fill = build(online: false);
      final result = await fill();
      expect(result.synced, isFalse);
      expect(await fill.exists(), isTrue);
      await expectLater(fill(), throwsA(isA<SampleYearExists>()));
      expect(await countRows(phone.db, 'payments'), result.added);
      expect(await phone.outboxCount(), result.added);
    });

    test('a shorter range adds only its own months', () async {
      final fill = build(online: false);
      final month = await fill(range: SampleRange.month);
      final three = sampleRangeStart(
        SampleRange.threeMonths,
        phone.clock.now(),
      ).millisecondsSinceEpoch;
      final all = SampleYear().generate(
        nowMs: phone.clock.nowMs(),
        ids: phone.ids,
      );
      final start = sampleRangeStart(
        SampleRange.month,
        phone.clock.now(),
      ).millisecondsSinceEpoch;
      expect(month.added, all.where((p) => p.paidAt >= start).length);
      expect(month.added, lessThan(all.where((p) => p.paidAt >= three).length));
      final rows = await phone.db.select(phone.db.payments).get();
      expect(rows.every((r) => r.paidAt >= start), isTrue);
    });

    test('ranges overlap without duplicates: the year after a month adds the '
        'rest, and the same range again adds nothing', () async {
      final fill = build(online: false);
      final month = await fill(range: SampleRange.month);
      await expectLater(
        fill(range: SampleRange.month),
        throwsA(isA<SampleYearExists>()),
      );
      final year = await fill(range: SampleRange.year);
      final all = SampleYear()
          .generate(nowMs: phone.clock.nowMs(), ids: phone.ids)
          .length;
      expect(month.added + year.added, all);
      expect(await countRows(phone.db, 'payments'), all);
      await expectLater(
        fill(range: SampleRange.threeMonths),
        throwsA(isA<SampleYearExists>()),
      );
    });

    test('the ranges start on 1 January, and the same day 3 months or 1 '
        'month back', () {
      final now = Myt.instant(2026, 12, 4, 15);
      String day(SampleRange r) {
        final w = Myt.wall(sampleRangeStart(r, now));
        return '${w.year}-${w.month}-${w.day} ${w.hour}:${w.minute}';
      }

      expect(day(SampleRange.year), '2026-1-1 0:0');
      expect(day(SampleRange.threeMonths), '2026-9-4 0:0');
      expect(day(SampleRange.month), '2026-11-4 0:0');
    });
  });

  group('Generate insights', () {
    GenerateInsights build({
      bool online = true,
      required Future<GeneratedInsight> Function(String month) generate,
      void Function()? onWritten,
    }) => GenerateInsights(
      online: () => online,
      engine: phone.engine,
      generate: generate,
      onWritten: onWritten,
    );

    Future<GeneratedInsight> ok(String m) async =>
        GeneratedInsight(month: m, written: true, template: false);

    test('syncs first, then each month in order with its progress', () async {
      await phone.savePayment('pay-1');
      final asked = <String>[];
      final events = <InsightsProgress>[];
      var refreshed = 0;
      final written =
          await build(
            generate: (m) async {
              // The payment is on the server before the first month.
              expect(await phone.outboxCount(), 0);
              asked.add(m);
              return GeneratedInsight(
                month: m,
                written: m != '2026-10',
                template: false,
              );
            },
            onWritten: () => refreshed++,
          )(const [
            YearMonth(2026, 10),
            YearMonth(2026, 11),
          ], onProgress: events.add);
      expect(asked, ['2026-10', '2026-11']);
      expect(written, 1);
      expect(refreshed, 1);
      expect(events.first.syncing, isTrue);
      expect(
        [for (final e in events.skip(1)) '${e.current}/${e.total}'],
        ['1/2', '2/2'],
      );
    });

    test('signed out it stops before syncing', () async {
      var asked = 0;
      await expectLater(
        build(online: false, generate: (m) async => (asked++, await ok(m)).$2)(
          const [YearMonth(2026, 11)],
        ),
        throwsA(isA<InsightsSignedOut>()),
      );
      expect(asked, 0);
      expect(phone.api.pushes + phone.api.pulls, 0);
    });

    test('a failed sync writes nothing and says why', () async {
      await phone.savePayment('pay-1');
      phone.api.offline = true;
      var asked = 0;
      await expectLater(
        build(generate: (m) async => (asked++, await ok(m)).$2)(const [
          YearMonth(2026, 11),
        ]),
        throwsA(
          isA<InsightsNotSynced>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );
      expect(asked, 0);
    });

    test('the first error stops it; months before it are kept', () async {
      var refreshed = 0;
      final asked = <String>[];
      await expectLater(
        build(
          generate: (m) async {
            asked.add(m);
            if (m == '2026-11') {
              throw const ApiFailure('AI_UNAVAILABLE', statusCode: 503);
            }
            return ok(m);
          },
          onWritten: () => refreshed++,
        )(const [
          YearMonth(2026, 10),
          YearMonth(2026, 11),
          YearMonth(2026, 12),
        ]),
        throwsA(isA<ApiFailure>()),
      );
      expect(asked, ['2026-10', '2026-11']);
      expect(refreshed, 1);
    });

    test('the months of each fill range, oldest first', () {
      final now = Myt.instant(2026, 12, 4, 15);
      List<String> months(SampleRange r) => [
        for (final m in monthsFrom(sampleRangeStart(r, now), now)) '$m',
      ];
      expect(months(SampleRange.year), [
        for (var m = 1; m <= 12; m++) '2026-${'$m'.padLeft(2, '0')}',
      ]);
      expect(months(SampleRange.threeMonths), [
        '2026-09',
        '2026-10',
        '2026-11',
        '2026-12',
      ]);
      expect(months(SampleRange.month), ['2026-11', '2026-12']);
    });
  });

  group('Delete all data', () {
    Future<void> seedPhone() async {
      await phone.savePayment('pay-1');
      await phone.sync();
      await phone.savePayment('pay-2', name: 'KK Mart');
      await seedCard(phone.db, 'card-1');
      final plan = await phone.db.select(phone.db.planTargets).getSingle();
      await phone.writer.savePlanTargets(
        plan.copyWith(needsPct: 60, wantsPct: 20),
      );
      await phone.db
          .into(phone.db.droppedNotifications)
          .insert(
            DroppedNotificationsCompanion.insert(
              dedupKey: 'x',
              droppedAt: 1,
              notificationKey: const Value(null),
            ),
          );
    }

    test(
      'server first, then the phone, then sync; nothing comes back',
      () async {
        await seedPhone();
        expect(await phone.store.cursor(), isNotNull);
        final steps = <ResetStep>[];
        final calls = <String>[];
        final me = testMe(username: 'meiling', needsConsent: false);
        final reset = ResetAllData(
          online: () => true,
          resetServer: () async {
            calls.add('server');
            // A sync asked for meanwhile waits until the phone is wiped.
            phone.engine.run();
            await Future<void>.delayed(const Duration(milliseconds: 10));
            expect(phone.api.pushes, 1);
            expect(await phone.outboxCount(), greaterThan(0));
            server.forget('payment', 'pay-1');
            return me;
          },
          useProfile: (m) async => calls.add('profile:${m.username}'),
          local: phone.local,
          engine: phone.engine,
          alsoClear: [() async => calls.add('log')],
          onWiped: () => calls.add('wiped'),
        );
        final pullsBefore = phone.api.pullSince.length;

        await reset(onStep: steps.add);

        expect(steps, [ResetStep.server, ResetStep.phone, ResetStep.sync]);
        expect(calls, ['server', 'log', 'wiped', 'profile:meiling']);
        // The held push never sent the old outbox.
        expect(phone.api.pushes, 1);
        expect(await countRows(phone.db, 'payments'), 0);
        expect(await countRows(phone.db, 'pending_payments'), 0);
        expect(await countRows(phone.db, 'dropped_notifications'), 0);
        expect(await phone.outboxCount(), 0);
        final plan = await phone.db.select(phone.db.planTargets).getSingle();
        expect([plan.needsPct, plan.wantsPct, plan.savingsPct], [50, 30, 20]);
        final cats = await phone.db.select(phone.db.categories).get();
        expect(cats.every((c) => c.isDefault), isTrue);
        // The cursor started again: the next pull was from the start.
        expect(phone.api.pullSince.sublist(pullsBefore), contains(null));
      },
    );

    test('a failed server step leaves the phone as it was', () async {
      await seedPhone();
      final steps = <ResetStep>[];
      final reset = ResetAllData(
        online: () => true,
        resetServer: () async => throw StateError('offline'),
        useProfile: (_) async {},
        local: phone.local,
        engine: phone.engine,
      );
      final outbox = await phone.outboxCount();
      final cursor = await phone.store.cursor();

      await expectLater(reset(onStep: steps.add), throwsStateError);

      expect(steps, [ResetStep.server]);
      expect(await countRows(phone.db, 'payments'), 2);
      expect(await countRows(phone.db, 'pending_payments'), 1);
      expect(await phone.outboxCount(), outbox);
      expect(await phone.store.cursor(), cursor);
      // Sync works again afterwards.
      expect((await phone.sync()).pushed, outbox);
    });

    test('signed out only the phone is wiped', () async {
      await seedPhone();
      var server = 0;
      final steps = <ResetStep>[];
      await ResetAllData(
        online: () => false,
        resetServer: () async {
          server++;
          return testMe();
        },
        useProfile: (_) async {},
        local: phone.local,
        engine: phone.engine,
      )(onStep: steps.add);
      expect(server, 0);
      expect(steps, [ResetStep.phone]);
      expect(await countRows(phone.db, 'payments'), 0);
      expect(await phone.outboxCount(), 0);
    });
  });
}
