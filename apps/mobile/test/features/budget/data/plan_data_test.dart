import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/budget.dart';
import 'package:bolui/core/di/repositories.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/budget/domain/entities/plan_targets.dart';
import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

void main() {
  late TestApp app;

  setUp(() => app = TestApp());
  tearDown(() => app.close());

  test(
    'plan targets start at 50/30/20 and save through the outbox (TR-SYN-01)',
    () async {
      final c = app.container();
      final repo = c.read(planTargetsRepositoryProvider);
      expect(await repo.get(), PlanTargets.defaults);
      await repo.save(
        const PlanTargets(needsPct: 60, wantsPct: 25, savingsPct: 15),
      );
      expect(
        await repo.get(),
        const PlanTargets(needsPct: 60, wantsPct: 25, savingsPct: 15),
      );
      final row = await app.db.select(app.db.planTargets).getSingle();
      expect(row.syncState, 'dirty');
      expect(row.updatedAt, app.clock.nowMs());
      final outbox = await app.db.select(app.db.syncOutbox).getSingle();
      expect(outbox.entity, 'plan_targets');
      expect(outbox.entityId, 'plan');
      expect(jsonDecode(outbox.payloadJson)['data'], {
        'needsPct': 60,
        'wantsPct': 25,
        'savingsPct': 15,
      });
    },
  );

  test('BR-BUD-07 targets that do not add up to 100 are refused', () async {
    final repo = app.container().read(planTargetsRepositoryProvider);
    await expectLater(
      repo.save(const PlanTargets(needsPct: 50, wantsPct: 30, savingsPct: 30)),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await app.db.select(app.db.syncOutbox).get(), isEmpty);
  });

  test(
    'TC-BUD-11 moving Food from Wants to Needs recalculates past months',
    () async {
      // A Food payment in October; the clock is in November.
      final oct = Myt.instant(2026, 10, 12, 13).millisecondsSinceEpoch;
      await seedPayment(
        app.db,
        'f',
        name: 'Kopi',
        categoryId: 'food',
        amount: '30.00',
        paidAt: oct,
      );
      await seedPayment(
        app.db,
        's',
        name: 'Boss',
        type: 'received',
        categoryId: 'salary',
        amount: '3000.00',
        paidAt: oct,
      );
      final c = app.container();
      const month = YearMonth(2026, 10);
      final sub = c.listen(planSummaryProvider(month), (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue();
      var s = c.read(planSummaryProvider(month)).requireValue;
      expect(s.wants.actual, Decimal.parse('30'));
      expect(s.needs.actual, Decimal.zero);
      expect(s.soFar, isFalse);

      await c.read(categoryRepositoryProvider).setBucket('food', Bucket.needs);
      await pumpEventQueue();
      s = c.read(planSummaryProvider(month)).requireValue;
      expect(s.wants.actual, Decimal.zero);
      expect(s.needs.actual, Decimal.parse('30'));
    },
  );

  test('the plan month switcher stops at the current month', () {
    final c = app.container();
    final now = c.read(currentMonthProvider);
    expect(now, const YearMonth(2026, 11));
    c.read(planMonthProvider.notifier).next();
    expect(c.read(planMonthProvider), now);
    c.read(planMonthProvider.notifier).previous();
    expect(c.read(planMonthProvider), const YearMonth(2026, 10));
    c.read(planMonthProvider.notifier).next();
    expect(c.read(planMonthProvider), now);
  });
}
