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

/// Plan → Categories: the Spent categories of each bucket in [month], largest
/// first. Same payments as the plan (BR-BUD-02); uncategorized ones have their
/// own line.
final planCategorySpendProvider = Provider.autoDispose
    .family<Map<Bucket, List<CategorySpend>>?, YearMonth>((ref, month) {
      final payments = ref.watch(planPaymentsProvider(month)).value;
      final categories = ref.watch(categoriesProvider).value;
      if (payments == null || categories == null) return null;
      final byId = {for (final c in categories) c.id: c};
      final sums = <String, (Decimal, int)>{};
      for (final p in payments) {
        if (p.isDeleted || p.ownTransfer || p.type != PaymentType.spent) {
          continue;
        }
        final c = byId[p.categoryId];
        if (c == null || c.type != PaymentType.spent || c.bucket == null) {
          continue;
        }
        final (sum, n) = sums[c.id] ?? (Decimal.zero, 0);
        sums[c.id] = (sum + p.amount, n + 1);
      }
      final result = {for (final b in Bucket.values) b: <CategorySpend>[]};
      for (final MapEntry(key: id, value: (sum, n)) in sums.entries) {
        final c = byId[id]!;
        result[c.bucket!]!.add(CategorySpend(c, sum, n));
      }
      for (final list in result.values) {
        list.sort((a, b) => b.amount.compareTo(a.amount));
      }
      return result;
    });
