import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:bolui/features/budget/domain/entities/plan_targets.dart';
import 'package:bolui/features/budget/domain/rules/spend_allowance.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

import 'plan_calculator_test.dart' show d, pay, plan;

int _at(int m, int day) => Myt.instant(2026, m, day, 12).millisecondsSinceEpoch;

void main() {
  const oct = YearMonth(2026, 10);
  const nov = YearMonth(2026, 11);

  test('the limit is Income × (Needs % + Wants %), less Spending, spread '
      'over the days left', () {
    final now = Myt.instant(2026, 11, 3, 12);
    final payments = [
      pay(
        '5000.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 1),
      ),
      pay('1500.00', category: 'bills', at: _at(11, 2)),
      pay('300.00', category: 'savings', at: _at(11, 2)),
    ];
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: nov, now: now),
      lastMonth: plan(payments, month: oct, now: now),
      now: now,
    )!;
    expect(a.fromEarlierMonth, isFalse);
    expect(a.incomeMonth, nov);
    expect(a.limit, d('4000'));
    // Moved to savings is not spending (BR-BUD-05).
    expect(a.spent, d('1500'));
    expect(a.left, d('2500'));
    // 3 Nov to 30 Nov: 28 days. 2,500 ÷ 28 = 89.2857…, rounded down.
    expect(a.daysLeft, 28);
    expect(a.perDay, d('89.28'));
  });

  test('custom targets change the limit', () {
    final now = Myt.instant(2026, 11, 30, 12);
    final payments = [
      pay(
        '4000.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 1),
      ),
    ];
    const t = PlanTargets(needsPct: 60, wantsPct: 30, savingsPct: 10);
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: nov, now: now, targets: t),
      lastMonth: plan(payments, month: oct, now: now, targets: t),
      now: now,
    )!;
    expect(a.limit, d('3600'));
    expect(a.daysLeft, 1);
    expect(a.perDay, d('3600'));
  });

  test('no income yet this month: last month\'s Income, this month\'s '
      'Spending', () {
    final now = Myt.instant(2026, 12, 3, 12);
    final payments = [
      pay(
        '4500.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 25),
      ),
      pay('900.00', category: 'food', at: _at(11, 26)),
      pay(
        '100.00',
        category: 'food',
        at: Myt.instant(2026, 12, 2, 12).millisecondsSinceEpoch,
      ),
    ];
    const dec = YearMonth(2026, 12);
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: dec, now: now),
      lastMonth: plan(payments, month: nov, now: now),
      now: now,
    )!;
    expect(a.fromEarlierMonth, isTrue);
    expect(a.incomeMonth, nov);
    expect(a.limit, d('3600'));
    expect(a.spent, d('100'));
    expect(a.daysLeft, 29);
  });

  test('a small transfer before payday does not shrink the limit: last '
      'month\'s larger Income is used', () {
    final now = Myt.instant(2026, 12, 3, 12);
    int dec(int day) => Myt.instant(2026, 12, day, 12).millisecondsSinceEpoch;
    final payments = [
      pay(
        '4500.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 25),
      ),
      pay('45.00', type: PaymentType.received, category: 'income', at: dec(1)),
      pay('200.00', category: 'food', at: dec(2)),
    ];
    const december = YearMonth(2026, 12);
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: december, now: now),
      lastMonth: plan(payments, month: nov, now: now),
      now: now,
    )!;
    expect(a.fromEarlierMonth, isTrue);
    expect(a.incomeMonth, nov);
    expect(a.limit, d('3600'));
    expect(a.left, d('3400'));
  });

  test('once this month\'s Income passes last month\'s, it is used', () {
    final now = Myt.instant(2026, 12, 26, 12);
    int dec(int day) => Myt.instant(2026, 12, day, 12).millisecondsSinceEpoch;
    final payments = [
      pay(
        '4500.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 25),
      ),
      pay('45.00', type: PaymentType.received, category: 'income', at: dec(1)),
      pay(
        '4500.00',
        type: PaymentType.received,
        category: 'income',
        at: dec(25),
      ),
    ];
    const december = YearMonth(2026, 12);
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: december, now: now),
      lastMonth: plan(payments, month: nov, now: now),
      now: now,
    )!;
    expect(a.fromEarlierMonth, isFalse);
    expect(a.incomeMonth, december);
    expect(a.limit, d('3636'));
  });

  test('over the limit: negative left and no daily amount', () {
    final now = Myt.instant(2026, 11, 20, 12);
    final payments = [
      pay(
        '1000.00',
        type: PaymentType.received,
        category: 'income',
        at: _at(11, 1),
      ),
      pay('900.00', category: 'food', at: _at(11, 2)),
    ];
    final a = SpendAllowance.of(
      thisMonth: plan(payments, month: nov, now: now),
      lastMonth: plan(payments, month: oct, now: now),
      now: now,
    )!;
    expect(a.left, d('-100'));
    expect(a.over, isTrue);
    expect(a.perDay, isNull);
  });

  test('no income in either month: none', () {
    final now = Myt.instant(2026, 11, 20, 12);
    final payments = [pay('10.00', category: 'food', at: _at(11, 2))];
    expect(
      SpendAllowance.of(
        thisMonth: plan(payments, month: nov, now: now),
        lastMonth: plan(payments, month: oct, now: now),
        now: now,
      ),
      isNull,
    );
  });
}
