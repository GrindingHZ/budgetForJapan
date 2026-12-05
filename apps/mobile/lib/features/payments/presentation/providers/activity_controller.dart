import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/router/activity_request.dart';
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
    // A link opened before Activity was first shown applies from the start;
    // later ones as they come.
    ref.listen(activityRequestProvider, (_, r) {
      if (r != null) _request(r);
    });
    final initial = ActivityState(month: current, currentMonth: current);
    final pending = ref.read(activityRequestProvider);
    if (pending == null || pending.key == _applied) return initial;
    _applied = pending.key;
    return _with(initial, pending);
  }

  /// The link already applied, so a rebuild does not apply it again.
  String? _applied;

  void _request(ActivityRequest r) {
    _applied = r.key;
    state = _with(state, r);
  }

  static ActivityState _with(ActivityState s, ActivityRequest r) => _shown(
    s,
    r.month,
    r.uncategorized
        ? const PaymentFilter(uncategorized: true)
        : PaymentFilter(categoryId: r.categoryId),
  );

  void previousMonth() =>
      state = state.copyWith(month: MonthNav.previous(state.month));

  void nextMonth() {
    final next = MonthNav.next(state.month, state.currentMonth);
    if (next != null) state = state.copyWith(month: next);
  }

  /// A month from the picker; never past the current one.
  void selectMonth(YearMonth m) => state = state.copyWith(
    month: m.compareTo(state.currentMonth) > 0 ? state.currentMonth : m,
  );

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

  /// Empty search, every category.
  void clearFilter() => state = state.copyWith(filter: const PaymentFilter());

  /// Plan → Categorise (BR-BUD-03, BR-BUD-10): the payments of [month] with no
  /// category. A month after the current one shows the current one.
  void showUncategorized(YearMonth month) =>
      _show(month, const PaymentFilter(uncategorized: true));

  /// Plan → a category: that category's payments of [month].
  void showCategory(YearMonth month, String categoryId) =>
      _show(month, PaymentFilter(categoryId: categoryId));

  void _show(YearMonth month, PaymentFilter filter) =>
      state = _shown(state, month, filter);

  static ActivityState _shown(
    ActivityState s,
    YearMonth month,
    PaymentFilter filter,
  ) => s.copyWith(
    month: month.compareTo(s.currentMonth) > 0 ? s.currentMonth : month,
    allTime: false,
    filter: filter,
  );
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

/// Spent per day of [month] (index 0 is day 1), own transfers and received
/// left out (BR-OWN-03). For the Activity daily chart.
List<Decimal> dailySpent(List<Payment> payments, YearMonth month) {
  final days = List<Decimal>.filled(month.days, Decimal.zero);
  for (final p in payments) {
    if (p.ownTransfer || p.type.isReceived || !month.containsMs(p.paidAt)) {
      continue;
    }
    final d = Myt.wallOfMs(p.paidAt).day - 1;
    days[d] += p.amount;
  }
  return days;
}
