import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/periods.dart';
import '../../domain/entities/payment.dart';
import '../../domain/usecases/filter_payments.dart';

/// Activity: month or all, search and category filter (spec 10.1).
class ActivityState {
  const ActivityState({
    required this.month,
    required this.currentMonth,
    this.allTime = false,
    this.filter = const PaymentFilter(),
  });

  final YearMonth month;
  final YearMonth currentMonth;
  final bool allTime;
  final PaymentFilter filter;

  ActivityState copyWith({
    YearMonth? month,
    bool? allTime,
    PaymentFilter? filter,
  }) => ActivityState(
    month: month ?? this.month,
    currentMonth: currentMonth,
    allTime: allTime ?? this.allTime,
    filter: filter ?? this.filter,
  );
}

class ActivityController extends Notifier<ActivityState> {
  @override
  ActivityState build() {
    ref.watch(sessionUserIdProvider);
    final current = ref.watch(calendarMonthProvider);
    return ActivityState(month: current, currentMonth: current);
  }

  void previousMonth() =>
      state = state.copyWith(month: MonthNav.previous(state.month));

  void nextMonth() {
    final next = MonthNav.next(state.month, state.currentMonth);
    if (next != null) state = state.copyWith(month: next);
  }

  void setAllTime(bool value) => state = state.copyWith(allTime: value);

  void setQuery(String q) => state = state.copyWith(
    filter: PaymentFilter(
      query: q,
      categoryId: state.filter.categoryId,
      uncategorized: state.filter.uncategorized,
    ),
  );

  /// [categoryId] null = all; [uncategorized] = only payments with no category.
  void setCategory(String? categoryId, {bool uncategorized = false}) =>
      state = state.copyWith(
        filter: PaymentFilter(
          query: state.filter.query,
          categoryId: categoryId,
          uncategorized: uncategorized,
        ),
      );

  /// Plan → Categorise (BR-BUD-03, BR-BUD-10): the payments of [month] with no
  /// category. A month after the current one shows the current one.
  void showUncategorized(YearMonth month) {
    final m = month.compareTo(state.currentMonth) > 0
        ? state.currentMonth
        : month;
    state = state.copyWith(
      month: m,
      allTime: false,
      filter: const PaymentFilter(uncategorized: true),
    );
  }
}

final activityControllerProvider =
    NotifierProvider<ActivityController, ActivityState>(ActivityController.new);

/// The payments of the selected month (MYT) or of all time, before the filter.
final activityPaymentsProvider = StreamProvider<List<Payment>>((ref) {
  final repo = ref.watch(paymentRepositoryProvider);
  final allTime = ref.watch(
    activityControllerProvider.select((s) => s.allTime),
  );
  final month = ref.watch(activityControllerProvider.select((s) => s.month));
  if (allTime) return repo.watchAll();
  final (start, end) = month.rangeMs;
  return repo.watchInRange(start, end);
});

/// The filtered list the screen shows.
final activityShownProvider = Provider<AsyncValue<List<Payment>>>((ref) {
  final filter = ref.watch(activityControllerProvider.select((s) => s.filter));
  return ref
      .watch(activityPaymentsProvider)
      .whenData((list) => filterPayments(list, filter));
});
