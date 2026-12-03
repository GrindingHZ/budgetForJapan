import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/budget.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/periods.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/rules/plan_calculator.dart';

/// The current MYT month (BR-BUD-01).
final currentMonthProvider = Provider<YearMonth>(
  (ref) => YearMonth.ofInstant(ref.watch(clockProvider).now()),
);

/// The month the Plan screen shows. Next stops at the current month.
class PlanMonthController extends Notifier<YearMonth> {
  @override
  YearMonth build() => ref.watch(currentMonthProvider);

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
