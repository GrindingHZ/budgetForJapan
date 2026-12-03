import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/budget.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/periods.dart';
import '../../../budget/domain/entities/plan_targets.dart';
import '../../../budget/domain/rules/plan_calculator.dart';
import '../../../budget/domain/rules/spend_allowance.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';

/// Home: the latest saved payments (spec 10.1).
final latestPaymentsProvider = StreamProvider<List<Payment>>(
  (ref) => ref
      .watch(paymentRepositoryProvider)
      .watchLatest(AppConstants.homeLatestCount),
);

/// The chart windows of the Home spending header.
enum SpendRange { week, month, threeMonths, year, all }

/// Cumulative spending over one [SpendRange], one point per MYT day.
class SpendOverview {
  const SpendOverview({
    required this.range,
    required this.total,
    required this.values,
    required this.days,
    required this.slots,
    required this.previous,
    required this.ranges,
    required this.hasPayments,
    this.compare,
  });

  final SpendRange range;

  /// Spending in the window so far.
  final Decimal total;

  /// Running total at the end of each day of [days].
  final List<double> values;

  /// The MYT dates of [values] (UTC DateTimes at 00:00).
  final List<DateTime> days;

  /// Days in the whole window, today's included: the month's length for
  /// [SpendRange.month], so the chart leaves the days to come empty.
  final int slots;

  /// Spending in the window just before, to the same point; null when there is
  /// no data that far back.
  final Decimal? previous;

  /// The ranges the data reaches back far enough for, in display order.
  final List<SpendRange> ranges;

  /// False before the first saved payment.
  final bool hasPayments;

  /// [SpendRange.month] only: last month's running total, one value per day
  /// from its 1st, as far as this month's days reach. Null without data that
  /// far back.
  final List<double>? compare;
}

/// The same rule as Spending in the plan (BR-BUD-02, BR-BUD-05, BR-BUD-06):
/// Spent, not an own transfer, not in a Savings-bucket category.
bool countsAsSpending(Payment p, Map<String, Category> categories) {
  if (p.isDeleted || p.ownTransfer || p.type != PaymentType.spent) {
    return false;
  }
  final c = p.categoryId == null ? null : categories[p.categoryId];
  final bucket = c != null && c.type == PaymentType.spent ? c.bucket : null;
  return bucket != Bucket.savings;
}

final _allPaymentsProvider = StreamProvider<List<Payment>>(
  (ref) => ref.watch(paymentRepositoryProvider).watchAll(),
);

DateTime _date(DateTime wall) => DateTime.utc(wall.year, wall.month, wall.day);

/// First day of [range]'s window that ends on [today].
DateTime rangeStart(SpendRange range, DateTime today, {DateTime? first}) =>
    switch (range) {
      SpendRange.week => DateTime.utc(today.year, today.month, today.day - 6),
      SpendRange.month => DateTime.utc(today.year, today.month, 1),
      SpendRange.threeMonths => DateTime.utc(
        today.year,
        today.month - 3,
        today.day + 1,
      ),
      SpendRange.year => DateTime.utc(
        today.year - 1,
        today.month,
        today.day + 1,
      ),
      SpendRange.all => first ?? today,
    };

/// The window before [range]'s, to the same point: last month to the same
/// day, or the same number of days before.
(DateTime, DateTime)? previousWindow(SpendRange range, DateTime today) {
  final start = rangeStart(range, today);
  switch (range) {
    case SpendRange.all:
      return null;
    case SpendRange.month:
      final days = DateTime.utc(today.year, today.month, 0).day;
      final day = today.day > days ? days : today.day;
      return (
        DateTime.utc(today.year, today.month - 1, 1),
        DateTime.utc(today.year, today.month - 1, day + 1),
      );
    default:
      final length = today.difference(start).inDays + 1;
      return (start.subtract(Duration(days: length)), start);
  }
}

/// Home: spending of the selected window, live.
final spendOverviewProvider = Provider.autoDispose
    .family<AsyncValue<SpendOverview>, SpendRange>((ref, range) {
      final payments = ref.watch(_allPaymentsProvider);
      final categories = ref.watch(categoriesProvider);
      if (payments.hasError && !payments.hasValue) {
        return AsyncError(payments.error!, payments.stackTrace!);
      }
      if (!payments.hasValue || !categories.hasValue) {
        return const AsyncLoading();
      }
      final byId = {for (final c in categories.requireValue) c.id: c};
      final today = _date(Myt.wall(ref.watch(clockProvider).now()));
      final daily = <DateTime, Decimal>{};
      DateTime? first;
      for (final p in payments.requireValue) {
        if (p.isDeleted) continue;
        final day = _date(Myt.wallOfMs(p.paidAt));
        if (first == null || day.isBefore(first)) first = day;
        if (!countsAsSpending(p, byId)) continue;
        daily[day] = (daily[day] ?? Decimal.zero) + p.amount;
      }

      final ranges = [
        SpendRange.week,
        SpendRange.month,
        for (final (r, before) in [
          (SpendRange.threeMonths, SpendRange.month),
          (SpendRange.year, SpendRange.threeMonths),
          (SpendRange.all, SpendRange.year),
        ])
          if (first != null && first.isBefore(rangeStart(before, today))) r,
      ];
      final shown = ranges.contains(range) ? range : SpendRange.month;
      var start = rangeStart(shown, today, first: first);
      if (start.isAfter(today)) start = today;

      Decimal sum(DateTime from, DateTime to) {
        var s = Decimal.zero;
        for (final MapEntry(key: day, value: v) in daily.entries) {
          if (!day.isBefore(from) && day.isBefore(to)) s += v;
        }
        return s;
      }

      final days = <DateTime>[];
      final values = <double>[];
      var running = Decimal.zero;
      for (
        var d = start;
        !d.isAfter(today);
        d = d.add(const Duration(days: 1))
      ) {
        running += daily[d] ?? Decimal.zero;
        days.add(d);
        values.add(running.toDouble());
      }

      final prev = previousWindow(shown, today);
      final reachesBack = first != null && first.isBefore(start);
      List<double>? compare;
      if (shown == SpendRange.month && reachesBack) {
        final from = DateTime.utc(today.year, today.month - 1, 1);
        final days = DateTime.utc(today.year, today.month, 0).day;
        final slots = DateTime.utc(today.year, today.month + 1, 0).day;
        var total = Decimal.zero;
        compare = [
          for (var i = 0; i < math.min(days, slots); i++)
            (total += daily[from.add(Duration(days: i))] ?? Decimal.zero)
                .toDouble(),
        ];
      }
      return AsyncData(
        SpendOverview(
          range: shown,
          total: running,
          values: values,
          days: days,
          slots: shown == SpendRange.month
              ? DateTime.utc(today.year, today.month + 1, 0).day
              : days.length,
          previous: prev != null && reachesBack ? sum(prev.$1, prev.$2) : null,
          ranges: ranges,
          hasPayments: first != null,
          compare: compare,
        ),
      );
    });

final _targetsProvider = StreamProvider<PlanTargets>(
  (ref) => ref.watch(planTargetsRepositoryProvider).watch(),
);

/// Home: what is left to spend this month with the Savings target kept
/// (BR-BUD-06, BR-BUD-07). Null without income this month or last.
final homeAllowanceProvider = Provider.autoDispose<AsyncValue<SpendAllowance?>>(
  (ref) {
    final payments = ref.watch(_allPaymentsProvider);
    final categories = ref.watch(categoriesProvider);
    final targets = ref.watch(_targetsProvider);
    for (final a in [payments, categories, targets]) {
      if (a.hasError && !a.hasValue) return AsyncError(a.error!, a.stackTrace!);
    }
    if (!payments.hasValue || !categories.hasValue || !targets.hasValue) {
      return const AsyncLoading();
    }
    final now = ref.watch(clockProvider).now();
    final month = YearMonth.ofInstant(now);
    PlanSummary plan(YearMonth m) => PlanCalculator.calculate(
      payments: payments.requireValue,
      categories: {for (final c in categories.requireValue) c.id: c},
      targets: targets.requireValue,
      month: m,
      now: now,
    );
    return AsyncData(
      SpendAllowance.of(
        thisMonth: plan(month),
        lastMonth: plan(month.plusMonths(-1)),
        now: now,
      ),
    );
  },
);

/// What the Home hero shows: what is left to spend, or what was spent.
enum HomeHero { left, spent }

/// The hero the user last chose; null until they choose (Left when there is
/// income, else Spent).
class HomeHeroController extends AsyncNotifier<HomeHero?> {
  static const key = 'home.hero';

  @override
  Future<HomeHero?> build() async {
    final saved = await ref.watch(prefsProvider).getString(key);
    return HomeHero.values.where((m) => m.name == saved).firstOrNull;
  }

  Future<void> set(HomeHero mode) async {
    state = AsyncData(mode);
    await ref.read(prefsProvider).setString(key, mode.name);
  }
}

final homeHeroProvider = AsyncNotifierProvider<HomeHeroController, HomeHero?>(
  HomeHeroController.new,
);
