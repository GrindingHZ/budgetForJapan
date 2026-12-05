import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/budget.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/clock.dart';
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

/// This month's cumulative spending, one point per MYT day, against last
/// month's to the same day.
class SpendOverview {
  const SpendOverview({
    required this.total,
    required this.values,
    required this.days,
    required this.slots,
    required this.previous,
    required this.hasPayments,
    this.compare,
  });

  /// Spending this month so far.
  final Decimal total;

  /// Running total at the end of each day of [days].
  final List<double> values;

  /// The MYT dates of [values] (UTC DateTimes at 00:00), the 1st to today.
  final List<DateTime> days;

  /// Days in the month, so the chart leaves the days to come empty.
  final int slots;

  /// Last month's spending to the same day; null without data that far back.
  final Decimal? previous;

  /// False before the first saved payment.
  final bool hasPayments;

  /// Last month's running total, one value per day from its 1st, as far as
  /// this month's days reach. Null without data that far back.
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

/// Home: this month's spending, live.
final spendOverviewProvider = Provider.autoDispose<AsyncValue<SpendOverview>>((
  ref,
) {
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

  final start = DateTime.utc(today.year, today.month, 1);
  final days = <DateTime>[];
  final values = <double>[];
  var running = Decimal.zero;
  for (var d = start; !d.isAfter(today); d = d.add(const Duration(days: 1))) {
    running += daily[d] ?? Decimal.zero;
    days.add(d);
    values.add(running.toDouble());
  }

  final slots = DateTime.utc(today.year, today.month + 1, 0).day;
  List<double>? compare;
  Decimal? previous;
  if (first != null && first.isBefore(start)) {
    final from = DateTime.utc(today.year, today.month - 1, 1);
    final lastDays = DateTime.utc(today.year, today.month, 0).day;
    var total = Decimal.zero;
    compare = [
      for (var i = 0; i < math.min(lastDays, slots); i++)
        (total += daily[from.add(Duration(days: i))] ?? Decimal.zero)
            .toDouble(),
    ];
    previous = Decimal.zero;
    final to = math.min(today.day, lastDays);
    for (var i = 0; i < to; i++) {
      previous =
          previous! + (daily[from.add(Duration(days: i))] ?? Decimal.zero);
    }
  }
  return AsyncData(
    SpendOverview(
      total: running,
      values: values,
      days: days,
      slots: slots,
      previous: previous,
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

/// When Home shows the hint that its two figures are a switch: the first
/// three visits until the user taps it, then once more after 14 days without
/// a tap.
abstract final class SwitchHintRule {
  static const maxShows = 3;
  static const gap = Duration(days: 14);

  static bool shows({
    required int shown,
    required int? tappedAt,
    required int? nudgedAt,
    required int now,
  }) {
    if (tappedAt == null) return shown < maxShows;
    return nudgedAt == null && now - tappedAt >= gap.inMilliseconds;
  }
}

/// Whether this Home visit plays the switch hint; showing it counts.
class HomeSwitchHintController extends AsyncNotifier<bool> {
  static const shownKey = 'home.switchHint.shown';
  static const tappedKey = 'home.switchHint.tappedAt';
  static const nudgedKey = 'home.switchHint.nudgedAt';

  @override
  Future<bool> build() async {
    final prefs = ref.watch(prefsProvider);
    final now = ref.read(clockProvider).nowMs();
    var tapped = await prefs.getInt(tappedKey);
    // A figure chosen before the hint existed: the switch is known.
    if (tapped == null &&
        await prefs.getString(HomeHeroController.key) != null) {
      tapped = now;
      await prefs.setInt(tappedKey, now);
    }
    final shown = await prefs.getInt(shownKey) ?? 0;
    final nudged = await prefs.getInt(nudgedKey);
    final show = SwitchHintRule.shows(
      shown: shown,
      tappedAt: tapped,
      nudgedAt: nudged,
      now: now,
    );
    if (show) {
      if (tapped == null) {
        await prefs.setInt(shownKey, shown + 1);
      } else {
        await prefs.setInt(nudgedKey, now);
      }
    }
    return show;
  }

  /// The user tapped the switch: no hint this visit, the clock restarts.
  Future<void> tapped() async {
    state = const AsyncData(false);
    await ref
        .read(prefsProvider)
        .setInt(tappedKey, ref.read(clockProvider).nowMs());
  }

  /// The hint has played.
  void done() => state = const AsyncData(false);
}

final homeSwitchHintProvider =
    AsyncNotifierProvider.autoDispose<HomeSwitchHintController, bool>(
      HomeSwitchHintController.new,
    );
