import 'package:decimal/decimal.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../entities/plan_targets.dart';

/// The status of one bucket (BR-BUD-08).
enum BucketStatus {
  /// Needs/Wants under 80% of the target; Savings at or above the target.
  onTrack,

  /// Needs/Wants from 80% to under 100%.
  closeToLimit,

  /// Needs/Wants at 100% or more ("over by RM X"); Savings when Spending is
  /// above Income (BR-BUD-06, TC-BUD-06: "over by" −leftover).
  over,

  /// Savings below the target ("short by RM X").
  short,
}

/// One bucket of the plan.
class BucketLine {
  const BucketLine({
    required this.actual,
    required this.targetPct,
    this.targetAmount,
    this.usedPercent,
    this.status,
    this.difference,
    this.moreThanIncome = false,
  });

  /// Above this a used percentage tells nothing (a small income early in the
  /// month makes it thousands of percent): show [moreThanIncome] words.
  static const maxShownPercent = 999;

  /// Needs or Wants spent; for Savings the leftover (Income − Spending).
  final Decimal actual;
  final int targetPct;

  /// targetPct × Income. Null when Income is 0 (BR-BUD-09).
  final Decimal? targetAmount;

  /// actual ÷ target in whole percent, rounded down. Null without a target.
  final int? usedPercent;

  /// Null when Income is 0 (BR-BUD-09).
  final BucketStatus? status;

  /// "over by" (over) or "short by" (Savings short). Else null.
  final Decimal? difference;

  /// Needs or Wants alone took more than the month's whole Income. Never
  /// for Savings.
  final bool moreThanIncome;

  /// [usedPercent] is too large to show as a number (see [maxShownPercent]).
  bool get percentOffScale => (usedPercent ?? 0) > maxShownPercent;
}

/// The 50/30/20 view of one month (spec 6).
class PlanSummary {
  const PlanSummary({
    required this.month,
    required this.soFar,
    required this.income,
    required this.needs,
    required this.wants,
    required this.savings,
    required this.movedToSavings,
    required this.uncategorizedSpent,
    required this.uncategorizedSpentCount,
    required this.uncategorizedReceivedCount,
    required this.spending,
    required this.leftover,
    required this.targets,
    this.pace,
  });

  final YearMonth month;

  /// The current month shows as "so far" (BR-BUD-11).
  final bool soFar;

  /// BR-BUD-03.
  final Decimal income;
  final BucketLine needs;
  final BucketLine wants;

  /// The leftover against the Savings target (BR-BUD-06, BR-BUD-08).
  final BucketLine savings;

  /// BR-BUD-05: Spent in Savings-bucket categories. Not spending.
  final Decimal movedToSavings;

  /// BR-BUD-10: Spent with no category. In Spending, in no bucket.
  final Decimal uncategorizedSpent;
  final int uncategorizedSpentCount;

  /// BR-BUD-03: "Categorise N payments to see your full income".
  final int uncategorizedReceivedCount;

  /// BR-BUD-06: Needs + Wants + Uncategorized Spent.
  final Decimal spending;

  /// BR-BUD-06: Income − Spending. Negative shows as "Over by RM X".
  final Decimal leftover;
  final PlanTargets targets;

  /// BR-BUD-11: "At this pace: RM X by month end". Null when not shown.
  final Decimal? pace;

  /// BR-BUD-09.
  bool get hasIncome => income > Decimal.zero;

  /// Spending is above Income: the leftover is negative ("Over by RM X").
  bool get spendingOverIncome => leftover < Decimal.zero;
}

/// The 50/30/20 calculator (BR-BUD-01…12). Pure; money is exact Decimal.
abstract final class PlanCalculator {
  static final _hundred = Decimal.fromInt(100);

  /// [payments] may hold more than the month: only those with paidAt in the
  /// MYT [month] count (BR-BUD-01). [categories] are the user's categories by
  /// id, with today's buckets: a moved category moves every month (BR-CAT-02).
  /// [expectedIncome], when given, stands in for the month's Income (Home
  /// measures the month against last month's Income before payday).
  static PlanSummary calculate({
    required List<Payment> payments,
    required Map<String, Category> categories,
    required PlanTargets targets,
    required YearMonth month,
    required DateTime now,
    Decimal? expectedIncome,
  }) {
    var income = Decimal.zero;
    var needs = Decimal.zero;
    var wants = Decimal.zero;
    var moved = Decimal.zero;
    var uncategorizedSpent = Decimal.zero;
    var uncategorizedSpentCount = 0;
    var uncategorizedReceivedCount = 0;

    for (final p in payments) {
      // BR-BUD-02: saved, not deleted, not own transfers. BR-BUD-01: this month.
      if (p.isDeleted || p.ownTransfer || !month.containsMs(p.paidAt)) continue;
      final c = p.categoryId == null ? null : categories[p.categoryId];
      if (p.type == PaymentType.received) {
        if (c == null || c.type != PaymentType.received) {
          uncategorizedReceivedCount++;
        } else if (c.countsAsIncome) {
          income += p.amount; // BR-BUD-03
        }
        continue;
      }
      final bucket = c != null && c.type == PaymentType.spent ? c.bucket : null;
      switch (bucket) {
        case Bucket.needs:
          needs += p.amount; // BR-BUD-04
        case Bucket.wants:
          wants += p.amount;
        case Bucket.savings:
          moved += p.amount; // BR-BUD-05
        case null:
          uncategorizedSpent += p.amount; // BR-BUD-10
          uncategorizedSpentCount++;
      }
    }

    if (expectedIncome != null) income = expectedIncome;
    final spending = needs + wants + uncategorizedSpent; // BR-BUD-06
    final leftover = income - spending;
    final hasIncome = income > Decimal.zero;

    return PlanSummary(
      month: month,
      soFar: month == YearMonth.ofInstant(now),
      income: income,
      needs: _limitLine(needs, targets.needsPct, income, hasIncome),
      wants: _limitLine(wants, targets.wantsPct, income, hasIncome),
      savings: _savingsLine(leftover, targets.savingsPct, income, hasIncome),
      movedToSavings: moved,
      uncategorizedSpent: uncategorizedSpent,
      uncategorizedSpentCount: uncategorizedSpentCount,
      uncategorizedReceivedCount: uncategorizedReceivedCount,
      spending: spending,
      leftover: leftover,
      targets: targets,
      pace: pace(spending: spending, month: month, now: now),
    );
  }

  /// targetPct × Income, exact.
  static Decimal targetAmount(int pct, Decimal income) =>
      (income * Decimal.fromInt(pct)).shift(-2);

  /// actual ÷ target in whole percent, rounded down. Null when target is 0.
  static int? usedPercent(Decimal actual, Decimal target) {
    if (target == Decimal.zero) return null;
    return ((actual * _hundred) / target).floor().toInt();
  }

  /// BR-BUD-08 for Needs and Wants, on exact fractions: used = actual ÷ target.
  /// Under 80%: on track; 80% to under 100%: close to limit; 100% or more: over.
  static BucketStatus limitStatus(Decimal actual, Decimal target) {
    if (target == Decimal.zero) {
      return actual > Decimal.zero ? BucketStatus.over : BucketStatus.onTrack;
    }
    if (actual >= target) return BucketStatus.over;
    // actual ÷ target ≥ 80 ÷ 100  ⇔  actual × 100 ≥ target × 80.
    if (actual * _hundred >=
        target * Decimal.fromInt(AppConstants.closeToLimitPercent)) {
      return BucketStatus.closeToLimit;
    }
    return BucketStatus.onTrack;
  }

  static BucketLine _limitLine(
    Decimal actual,
    int pct,
    Decimal income,
    bool hasIncome,
  ) {
    if (!hasIncome) return BucketLine(actual: actual, targetPct: pct);
    final target = targetAmount(pct, income);
    final status = limitStatus(actual, target);
    return BucketLine(
      actual: actual,
      targetPct: pct,
      targetAmount: target,
      usedPercent: usedPercent(actual, target),
      status: status,
      difference: status == BucketStatus.over ? actual - target : null,
      moreThanIncome: actual > income,
    );
  }

  /// BR-BUD-08 for Savings: leftover ≥ target = on track, else short by the
  /// difference. A negative leftover is "over by" what was spent above Income
  /// (BR-BUD-06), the same amount the leftover line shows, not short by the
  /// target plus that.
  static BucketLine _savingsLine(
    Decimal leftover,
    int pct,
    Decimal income,
    bool hasIncome,
  ) {
    if (!hasIncome) return BucketLine(actual: leftover, targetPct: pct);
    final target = targetAmount(pct, income);
    final (status, difference) = leftover < Decimal.zero
        ? (BucketStatus.over, -leftover)
        : leftover >= target
        ? (BucketStatus.onTrack, null)
        : (BucketStatus.short, target - leftover);
    return BucketLine(
      actual: leftover,
      targetPct: pct,
      targetAmount: target,
      usedPercent: usedPercent(leftover, target),
      status: status,
      difference: difference,
    );
  }

  /// BR-BUD-11: Spending ÷ days passed × days in month, for the current MYT
  /// month from day 5 on. Null otherwise.
  static Decimal? pace({
    required Decimal spending,
    required YearMonth month,
    required DateTime now,
  }) {
    if (month != YearMonth.ofInstant(now)) return null;
    final day = Myt.wall(now).day;
    if (day < AppConstants.paceFromDay) return null;
    final value =
        (spending * Decimal.fromInt(month.days)) / Decimal.fromInt(day);
    return Money.round(value.toDecimal(scaleOnInfinitePrecision: 6));
  }
}
