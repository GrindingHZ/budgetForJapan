import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/budget/domain/entities/plan_targets.dart';
import 'package:bolui/features/budget/domain/rules/plan_calculator.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';
import 'package:bolui/features/payments/domain/entities/payment.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import '../../../support/categories.dart';

Decimal d(String v) => Decimal.parse(v);

/// 15 Nov 2026 12:00 MYT.
final mid = Myt.instant(2026, 11, 15, 12);
const nov = YearMonth(2026, 11);

var _n = 0;
Payment pay(
  String amount, {
  PaymentType type = PaymentType.spent,
  String? category,
  bool own = false,
  int? at,
  bool deleted = false,
}) {
  final id = 'p${++_n}';
  final paidAt = at ?? mid.millisecondsSinceEpoch;
  return Payment(
    id: id,
    amount: d(amount),
    type: type,
    ownTransfer: own,
    counterpartyName: 'X',
    counterpartyKey: 'x',
    categoryId: category,
    paidAt: paidAt,
    source: PaymentSource.manual,
    dedupKey: id,
    createdAt: paidAt,
    updatedAt: paidAt,
    deletedAt: deleted ? paidAt : null,
  );
}

PlanSummary plan(
  List<Payment> payments, {
  List<Category>? categories,
  PlanTargets targets = PlanTargets.defaults,
  YearMonth month = nov,
  DateTime? now,
}) => PlanCalculator.calculate(
  payments: payments,
  categories: {
    for (final c in categories ?? defaultCategoryEntities()) c.id: c,
  },
  targets: targets,
  month: month,
  now: now ?? Myt.instant(2026, 12, 10),
);

void main() {
  test(
    'TC-BUD-01 the worked example BR-BUD-12: every number as in the example',
    () {
      final s = plan([
        pay('5000.00', type: PaymentType.received, category: 'income'),
        pay('1500.00', category: 'bills'),
        pay('800.00', category: 'groceries'),
        pay('1700.00', category: 'food'),
        pay('500.00', category: 'savings'),
      ]);
      expect(s.income, d('5000'));
      expect(s.needs.actual, d('2300'));
      expect(s.needs.targetAmount, d('2500'));
      expect(s.needs.usedPercent, 92);
      expect(s.needs.status, BucketStatus.closeToLimit);
      expect(s.wants.actual, d('1700'));
      expect(s.wants.targetAmount, d('1500'));
      expect(s.wants.usedPercent, 113);
      expect(s.wants.status, BucketStatus.over);
      expect(s.wants.difference, d('200'));
      expect(s.uncategorizedSpent, d('0'));
      expect(s.movedToSavings, d('500'));
      expect(s.spending, d('4000'));
      expect(s.leftover, d('1000'));
      expect(s.savings.actual, d('1000'));
      expect(s.savings.targetAmount, d('1000'));
      expect(s.savings.status, BucketStatus.onTrack);
      expect(s.savings.difference, isNull);
      expect(s.hasIncome, isTrue);
    },
  );

  test('TC-BUD-02 income RM 0: amounts shown, percentages "–", no status', () {
    final s = plan([pay('120.00', category: 'food')]);
    expect(s.income, Decimal.zero);
    expect(s.hasIncome, isFalse);
    expect(s.wants.actual, d('120'));
    for (final line in [s.needs, s.wants, s.savings]) {
      expect(line.usedPercent, isNull);
      expect(line.status, isNull);
      expect(line.targetAmount, isNull);
    }
    expect(s.leftover, d('-120'));
  });

  test(
    'TC-BUD-03 own transfers RM 500 Spent and Received: no effect on any total',
    () {
      final base = [
        pay('3000.00', type: PaymentType.received, category: 'income'),
        pay('100.00', category: 'food'),
      ];
      final a = plan(base);
      final b = plan([
        ...base,
        pay('500.00', own: true, category: 'other'),
        pay(
          '500.00',
          own: true,
          type: PaymentType.received,
          category: 'income',
        ),
        pay('500.00', own: true),
      ]);
      expect(b.income, a.income);
      expect(b.spending, a.spending);
      expect(b.wants.actual, a.wants.actual);
      expect(b.leftover, a.leftover);
      expect(b.uncategorizedSpentCount, 0);
    },
  );

  test('TC-BUD-04 a refund RM 50 is not income (BR-CAT-03)', () {
    final s = plan([
      pay('1000.00', type: PaymentType.received, category: 'income'),
      pay('50.00', type: PaymentType.received, category: 'refund'),
      pay('20.00', type: PaymentType.received, category: 'refund'),
    ]);
    expect(s.income, d('1000'));
    expect(s.uncategorizedReceivedCount, 0);
  });

  test(
    'TC-BUD-05 ASB RM 500 (Savings bucket): not spending; shown as moved to savings',
    () {
      final s = plan([
        pay('2000.00', type: PaymentType.received, category: 'income'),
        pay('500.00', category: 'savings'),
      ]);
      expect(s.spending, Decimal.zero);
      expect(s.movedToSavings, d('500'));
      expect(s.leftover, d('2000'));
    },
  );

  test(
    'TC-BUD-06 spending above income: Savings is negative (shown "Over by RM X")',
    () {
      final s = plan([
        pay('1000.00', type: PaymentType.received, category: 'income'),
        pay('1200.00', category: 'food'),
      ]);
      expect(s.leftover, d('-200'));
      expect(s.spendingOverIncome, isTrue);
      // The same amount as the leftover line, not target 200 − (−200).
      expect(s.savings.status, BucketStatus.over);
      expect(s.savings.difference, d('200'));
    },
  );

  test('a leftover under the Savings target is short by the difference', () {
    final s = plan([
      pay('1000.00', type: PaymentType.received, category: 'income'),
      pay('900.00', category: 'food'),
    ]);
    expect(s.savings.status, BucketStatus.short);
    expect(s.savings.difference, d('100'));
    expect(s.spendingOverIncome, isFalse);
  });

  test('a tiny income early in the month: percentages off scale', () {
    final s = plan([
      pay('45.00', type: PaymentType.received, category: 'income'),
      pay('1569.25', category: 'bills'),
      pay('196.25', category: 'food'),
      pay('144.25', category: 'food'),
    ]);
    expect(s.needs.usedPercent, 6974);
    expect(s.needs.percentOffScale, isTrue);
    expect(s.needs.moreThanIncome, isTrue);
    expect(s.wants.moreThanIncome, isTrue);
    expect(s.savings.status, BucketStatus.over);
    expect(s.savings.difference, -s.leftover);
    expect(s.savings.moreThanIncome, isFalse);

    final normal = plan([
      pay('5000.00', type: PaymentType.received, category: 'income'),
      pay('2300.00', category: 'bills'),
    ]);
    expect(normal.needs.percentOffScale, isFalse);
    expect(normal.needs.moreThanIncome, isFalse);
  });

  test(
    'TC-BUD-08 a payment at 2026-11-30T16:30Z (1 Dec 00:30 MYT) counts in December',
    () {
      final p = pay(
        '10.00',
        category: 'food',
        at: DateTime.utc(2026, 11, 30, 16, 30).millisecondsSinceEpoch,
      );
      expect(plan([p], month: nov).wants.actual, Decimal.zero);
      expect(plan([p], month: const YearMonth(2026, 12)).wants.actual, d('10'));
    },
  );

  test(
    'TC-BUD-09 Wants used 79.99%, 80%, 100% → on track, close to limit, over',
    () {
      PlanSummary wants(String amount) => plan([
        pay('10000.00', type: PaymentType.received, category: 'income'),
        pay(amount, category: 'food'),
      ]);
      // Target 30% of 10,000 = 3,000.
      expect(wants('2399.70').wants.status, BucketStatus.onTrack); // 79.99%
      expect(wants('2399.70').wants.usedPercent, 79);
      expect(wants('2400.00').wants.status, BucketStatus.closeToLimit); // 80%
      expect(wants('2999.99').wants.status, BucketStatus.closeToLimit);
      expect(wants('3000.00').wants.status, BucketStatus.over); // 100%
      expect(wants('3000.00').wants.difference, Decimal.zero);
    },
  );

  test(
    'BR-BUD-08 exact fractions: 80% of an odd target is compared exactly',
    () {
      // 80% of 9.99 is 7.992.
      expect(
        PlanCalculator.limitStatus(d('7.992'), d('9.99')),
        BucketStatus.closeToLimit,
      );
      expect(
        PlanCalculator.limitStatus(d('7.9919'), d('9.99')),
        BucketStatus.onTrack,
      );
      expect(
        PlanCalculator.limitStatus(d('9.99'), d('9.99')),
        BucketStatus.over,
      );
      expect(PlanCalculator.limitStatus(d('0'), d('0')), BucketStatus.onTrack);
      expect(PlanCalculator.limitStatus(d('1'), d('0')), BucketStatus.over);
    },
  );

  test('TC-BUD-10 day 4 and day 5 of the month: pace hidden, then shown', () {
    final payments = [
      pay(
        '400.00',
        category: 'food',
        at: Myt.instant(2026, 11, 1, 9).millisecondsSinceEpoch,
      ),
    ];
    final day4 = plan(payments, now: Myt.instant(2026, 11, 4, 23, 59));
    expect(day4.soFar, isTrue);
    expect(day4.pace, isNull);
    final day5 = plan(payments, now: Myt.instant(2026, 11, 5, 0, 1));
    // 400 ÷ 5 × 30 = 2,400.
    expect(day5.pace, d('2400'));
    final past = plan(payments, now: Myt.instant(2026, 12, 5));
    expect(past.soFar, isFalse);
    expect(past.pace, isNull);
  });

  test('BR-BUD-11 pace is rounded to 2 places', () {
    final s = plan([
      pay(
        '100.00',
        category: 'food',
        at: Myt.instant(2026, 11, 1, 9).millisecondsSinceEpoch,
      ),
    ], now: Myt.instant(2026, 11, 7, 12));
    expect(s.pace, d('428.57')); // 100 ÷ 7 × 30
  });

  test(
    'TC-BUD-11 Food moved from Wants to Needs: the same month recalculates',
    () {
      final payments = [
        pay('1000.00', type: PaymentType.received, category: 'income'),
        pay('300.00', category: 'food'),
      ];
      final before = plan(payments);
      expect(before.wants.actual, d('300'));
      expect(before.needs.actual, Decimal.zero);
      final moved = withCategory(
        defaultCategoryEntities(),
        'food',
        (c) => copyCategory(c, bucket: Bucket.needs),
      );
      final after = plan(payments, categories: moved);
      expect(after.wants.actual, Decimal.zero);
      expect(after.needs.actual, d('300'));
    },
  );

  test('BR-BUD-03 / BR-BUD-10 uncategorized lines and the income prompt', () {
    final s = plan([
      pay('1000.00', type: PaymentType.received, category: 'income'),
      pay('200.00', type: PaymentType.received),
      pay('300.00', type: PaymentType.received),
      pay('45.50'),
      pay('4.50', category: 'deleted-category'),
    ]);
    expect(s.income, d('1000'));
    expect(s.uncategorizedReceivedCount, 2);
    expect(s.uncategorizedSpent, d('50'));
    expect(s.uncategorizedSpentCount, 2);
    expect(s.spending, d('50'));
    expect(s.needs.actual + s.wants.actual, Decimal.zero);
  });

  test('BR-BUD-02 deleted payments and other months do not count', () {
    final s = plan([
      pay('100.00', category: 'food', deleted: true),
      pay(
        '100.00',
        category: 'food',
        at: Myt.instant(2026, 10, 31, 23, 59).millisecondsSinceEpoch,
      ),
      pay('7.00', category: 'food'),
    ]);
    expect(s.wants.actual, d('7'));
  });

  test('BR-BUD-07 targets are used: 60/20/20', () {
    final s = plan([
      pay('1000.00', type: PaymentType.received, category: 'income'),
      pay('500.00', category: 'groceries'),
    ], targets: const PlanTargets(needsPct: 60, wantsPct: 20, savingsPct: 20));
    expect(s.needs.targetAmount, d('600'));
    expect(s.wants.targetAmount, d('200'));
    expect(s.needs.status, BucketStatus.closeToLimit); // 83%
  });

  test(
    'BR-BUD-07 PlanTargets.isValid: whole numbers 0–100 that add up to 100',
    () {
      expect(PlanTargets.defaults.isValid, isTrue);
      expect(
        const PlanTargets(needsPct: 50, wantsPct: 30, savingsPct: 30).isValid,
        isFalse,
      );
      expect(
        const PlanTargets(needsPct: 100, wantsPct: 0, savingsPct: 0).isValid,
        isTrue,
      );
      expect(
        const PlanTargets(needsPct: 110, wantsPct: -10, savingsPct: 0).isValid,
        isFalse,
      );
    },
  );
}
