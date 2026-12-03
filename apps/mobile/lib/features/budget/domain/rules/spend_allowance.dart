import 'package:decimal/decimal.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import 'plan_calculator.dart';

/// What the month lets the user spend while the Savings target stays
/// protected: Income × (Needs % + Wants %), less Spending (BR-BUD-06).
class SpendAllowance {
  const SpendAllowance({
    required this.incomeMonth,
    required this.fromEarlierMonth,
    required this.limit,
    required this.spent,
    required this.daysLeft,
  });

  /// The month whose Income the limit is based on.
  final YearMonth incomeMonth;

  /// This month's Income so far is below last month's (the salary has not
  /// come yet): the limit uses last month's Income.
  final bool fromEarlierMonth;

  /// Income × (Needs % + Wants %), exact.
  final Decimal limit;

  /// This month's Spending (BR-BUD-06).
  final Decimal spent;

  /// Days of the month still to come, today's included (≥ 1).
  final int daysLeft;

  /// Negative when Spending is above the limit.
  Decimal get left => limit - spent;

  bool get over => left < Decimal.zero;

  /// What is left spread over [daysLeft], rounded down to the sen so the
  /// days add up to no more than what is left. Null when nothing is left.
  Decimal? get perDay {
    if (left <= Decimal.zero) return null;
    final share = (left / Decimal.fromInt(daysLeft)).toDecimal(
      scaleOnInfinitePrecision: 6,
    );
    return share.floor(scale: Money.scale);
  }

  /// [thisMonth] is the current month's plan, [lastMonth] the one before.
  /// Uses whichever Income is larger: before payday, this month's Income is
  /// only small transfers, and a limit built on it says nothing. Null when
  /// neither month has Income.
  static SpendAllowance? of({
    required PlanSummary thisMonth,
    required PlanSummary lastMonth,
    required DateTime now,
  }) {
    if (!thisMonth.hasIncome && !lastMonth.hasIncome) return null;
    final base = lastMonth.income > thisMonth.income ? lastMonth : thisMonth;
    final t = thisMonth.targets;
    final day = Myt.wall(now).day;
    return SpendAllowance(
      incomeMonth: base.month,
      fromEarlierMonth: !identical(base, thisMonth),
      limit: PlanCalculator.targetAmount(t.needsPct + t.wantsPct, base.income),
      spent: thisMonth.spending,
      daysLeft: (thisMonth.month.days - day + 1).clamp(1, 31),
    );
  }
}
