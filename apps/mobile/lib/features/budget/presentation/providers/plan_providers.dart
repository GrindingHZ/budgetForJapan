import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/budget.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/periods.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/rules/plan_calculator.dart';

/// The current MYT month (BR-BUD-01).
final currentMonthProvider = Provider<YearMonth>(
  (ref) => ref.watch(calendarMonthProvider),
);

/// The month the Plan screen shows. Next stops at the current month.
class PlanMonthController extends Notifier<YearMonth> {
  @override
  YearMonth build() {
    ref.watch(sessionUserIdProvider);
    return ref.watch(currentMonthProvider);
  }

  void previous() => state = MonthNav.previous(state);

  void next() {
    final n = MonthNav.next(state, ref.read(currentMonthProvider));
    if (n != null) state = n;
  }

  /// A month from the picker; never past the current one.
  void select(YearMonth m) {
    final current = ref.read(currentMonthProvider);
    state = m.compareTo(current) > 0 ? current : m;
  }
}

final planMonthProvider = NotifierProvider<PlanMonthController, YearMonth>(
  PlanMonthController.new,
);

/// The 50/30/20 targets, live (BR-BUD-07).
final planTargetsProvider = StreamProvider<PlanTargets>(
  (ref) => ref.watch(planTargetsRepositoryProvider).watch(),
);

/// The saved payments of one MYT month, live.
final planPaymentsProvider = StreamProvider.autoDispose
    .family<List<Payment>, YearMonth>((ref, month) {
      final (start, end) = month.rangeMs;
      return ref.watch(paymentRepositoryProvider).watchInRange(start, end);
    });

/// The plan of one month (spec 6). Recalculated when a payment, a category
/// (its bucket, BR-CAT-02) or the targets change.
final planSummaryProvider = Provider.autoDispose
    .family<AsyncValue<PlanSummary>, YearMonth>((ref, month) {
      final payments = ref.watch(planPaymentsProvider(month));
      final categories = ref.watch(categoriesProvider);
      final targets = ref.watch(planTargetsProvider);
      for (final a in [payments, categories, targets]) {
        if (a.hasError && !a.hasValue) {
          return AsyncError<PlanSummary>(a.error!, a.stackTrace!);
        }
      }
      if (!payments.hasValue || !categories.hasValue || !targets.hasValue) {
        return const AsyncLoading<PlanSummary>();
      }
      return AsyncData(
        PlanCalculator.calculate(
          payments: payments.requireValue,
          categories: {for (final c in categories.requireValue) c.id: c},
          targets: targets.requireValue,
          month: month,
          now: ref.watch(clockProvider).now(),
        ),
      );
    });

/// Home: this month's plan against last month's Income until this month's
/// passes it, the same basis as the Home limit (SpendAllowance). The month
/// is the earlier one when its Income is used, else null.
final homePlanSummaryProvider =
    Provider.autoDispose<AsyncValue<(PlanSummary, YearMonth?)>>((ref) {
      final month = ref.watch(currentMonthProvider);
      final earlier = month.plusMonths(-1);
      final thisMonth = ref.watch(planSummaryProvider(month));
      final lastMonth = ref.watch(planSummaryProvider(earlier));
      if (thisMonth.hasError && !thisMonth.hasValue) {
        return AsyncError(thisMonth.error!, thisMonth.stackTrace!);
      }
      if (!thisMonth.hasValue) return const AsyncLoading();
      final s = thisMonth.requireValue;
      final last = lastMonth.value;
      if (last == null || last.income <= s.income) return AsyncData((s, null));
      return AsyncData((
        PlanCalculator.calculate(
          payments: ref.watch(planPaymentsProvider(month)).requireValue,
          categories: {
            for (final c in ref.watch(categoriesProvider).requireValue) c.id: c,
          },
          targets: ref.watch(planTargetsProvider).requireValue,
          month: month,
          now: ref.watch(clockProvider).now(),
          expectedIncome: last.income,
        ),
        earlier,
      ));
    });

/// Saves the targets through the outbox (TR-SYN-01).
final savePlanTargetsProvider = Provider<Future<void> Function(PlanTargets)>(
  (ref) =>
      (targets) => ref.read(planTargetsRepositoryProvider).save(targets),
);

/// What one category of a bucket took in a month.
class CategorySpend {
  const CategorySpend(this.category, this.amount, this.count);

  final Category category;
  final Decimal amount;
  final int count;
}

/// What each Spent category with a bucket took, by category id, over the
/// same payments as the plan (BR-BUD-02). With [toDay] only up to that day of
/// the month (MYT).
Map<String, (Decimal, int)> categorySums(
  List<Payment> payments,
  Map<String, Category> byId, {
  int? toDay,
}) {
  final sums = <String, (Decimal, int)>{};
  for (final p in payments) {
    if (p.isDeleted || p.ownTransfer || p.type != PaymentType.spent) continue;
    if (toDay != null && Myt.wallOfMs(p.paidAt).day > toDay) continue;
    final c = byId[p.categoryId];
    if (c == null || c.type != PaymentType.spent || c.bucket == null) continue;
    final (sum, n) = sums[c.id] ?? (Decimal.zero, 0);
    sums[c.id] = (sum + p.amount, n + 1);
  }
  return sums;
}

/// A change in whole percent and its direction; null when there is nothing
/// to compare with, or no change worth showing (0%).
({int percent, bool up})? changeOf(Decimal now, Decimal before) {
  if (before <= Decimal.zero) return null;
  final diff = now - before;
  final pct = ((diff.abs() * Decimal.fromInt(100)) / before)
      .toDecimal(scaleOnInfinitePrecision: 6)
      .round()
      .toBigInt()
      .toInt();
  if (pct == 0) return null;
  return (percent: pct, up: diff > Decimal.zero);
}

/// Plan → Categories: the Spent categories of each bucket in [month], largest
/// first. Same payments as the plan (BR-BUD-02); uncategorized ones have their
/// own line.
final planCategorySpendProvider = Provider.autoDispose
    .family<Map<Bucket, List<CategorySpend>>?, YearMonth>((ref, month) {
      final payments = ref.watch(planPaymentsProvider(month)).value;
      final categories = ref.watch(categoriesProvider).value;
      if (payments == null || categories == null) return null;
      final byId = {for (final c in categories) c.id: c};
      final result = {for (final b in Bucket.values) b: <CategorySpend>[]};
      for (final MapEntry(key: id, value: (sum, n)) in categorySums(
        payments,
        byId,
      ).entries) {
        final c = byId[id]!;
        result[c.bucket!]!.add(CategorySpend(c, sum, n));
      }
      for (final list in result.values) {
        list.sort((a, b) => b.amount.compareTo(a.amount));
      }
      return result;
    });

/// Plan → Categories: what each category took the month before [month], by
/// category id. For the current month only up to today's day of the month,
/// so a month so far meets a fair match.
final planCategoryBeforeProvider = Provider.autoDispose
    .family<Map<String, Decimal>?, YearMonth>((ref, month) {
      final payments = ref.watch(planPaymentsProvider(month.plusMonths(-1)));
      final categories = ref.watch(categoriesProvider).value;
      if (!payments.hasValue || categories == null) return null;
      final current = month == ref.watch(currentMonthProvider);
      final today = Myt.wall(ref.watch(clockProvider).now()).day;
      return {
        for (final MapEntry(key: id, value: (sum, _)) in categorySums(
          payments.requireValue,
          {for (final c in categories) c.id: c},
          toDay: current ? today : null,
        ).entries)
          id: sum,
      };
    });
