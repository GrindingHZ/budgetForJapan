import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/di/session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/periods.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../data/datasources/remote/insights_remote.dart';
import '../../domain/entities/insight.dart';
import '../../domain/repositories/insights_repository.dart';
import '../../domain/rules/month_spending.dart';

final insightsRepositoryProvider = Provider<InsightsRepository>(
  (ref) => InsightsRemote(ref.watch(apiDioProvider)),
);

/// The Insights list: months newest first, with cursor paging.
class InsightsListState {
  const InsightsListState({
    this.items = const [],
    this.nextCursor,
    this.loadingMore = false,
  });

  final List<InsightMonth> items;
  final String? nextCursor;
  final bool loadingMore;

  bool get hasMore => nextCursor != null;
}

class InsightsListController extends AsyncNotifier<InsightsListState> {
  static const pageSize = 20;

  @override
  Future<InsightsListState> build() async {
    ref.watch(accountDataGenerationProvider);
    // BR-ACC-01: insights need an account with consent.
    if (!ref.watch(onlineFeaturesEnabledProvider)) {
      return const InsightsListState();
    }
    final page = await ref
        .read(insightsRepositoryProvider)
        .list(limit: pageSize);
    return InsightsListState(items: page.items, nextCursor: page.nextCursor);
  }

  /// Loads the next page. A failure keeps the loaded months.
  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(
      InsightsListState(
        items: s.items,
        nextCursor: s.nextCursor,
        loadingMore: true,
      ),
    );
    try {
      final page = await ref
          .read(insightsRepositoryProvider)
          .list(cursor: s.nextCursor, limit: pageSize);
      final seen = {for (final i in s.items) i.month};
      state = AsyncData(
        InsightsListState(
          items: [
            ...s.items,
            ...page.items.where((i) => !seen.contains(i.month)),
          ],
          nextCursor: page.nextCursor,
        ),
      );
    } catch (_) {
      state = AsyncData(s);
    }
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// A month read on its own page is newer than the list: its line takes
  /// the written time and source (a summary written again since the list
  /// loaded). A month missing from a fully loaded list reloads it.
  void showRead(Insight insight) {
    final s = state.value;
    if (s == null) return;
    final i = s.items.indexWhere((m) => m.month == insight.month);
    if (i < 0) {
      if (!s.hasMore) ref.invalidateSelf();
      return;
    }
    final old = s.items[i];
    if (old.writtenAt == insight.writtenAt &&
        old.summarySource == insight.summarySource) {
      return;
    }
    state = AsyncData(
      InsightsListState(
        items: [
          for (final m in s.items)
            m.month == insight.month
                ? InsightMonth(
                    month: m.month,
                    monthLabel: insight.monthLabel,
                    summarySource: insight.summarySource,
                    writtenAt: insight.writtenAt,
                  )
                : m,
        ],
        nextCursor: s.nextCursor,
        loadingMore: s.loadingMore,
      ),
    );
  }
}

final insightsListProvider =
    AsyncNotifierProvider<InsightsListController, InsightsListState>(
      InsightsListController.new,
    );

/// One month: the stored summary with the live facts (BR-INS-05/06). Read
/// again on open, so edits made since are reflected (TC-INS-07).
final insightProvider = FutureProvider.autoDispose.family<Insight, String>((
  ref,
  month,
) async {
  final insight = await ref.watch(insightsRepositoryProvider).month(month);
  if (ref.mounted) ref.read(insightsListProvider.notifier).showRead(insight);
  return insight;
});

final _paymentsProvider = StreamProvider.autoDispose<List<Payment>>(
  (ref) => ref.watch(paymentRepositoryProvider).watchAll(),
);

/// Spending per MYT month from the payments on this phone, live. Months with
/// no spending are missing.
final monthSpendingProvider =
    Provider.autoDispose<AsyncValue<Map<YearMonth, Decimal>>>((ref) {
      final payments = ref.watch(_paymentsProvider);
      final categories = ref.watch(categoriesProvider);
      if (payments.hasError && !payments.hasValue) {
        return AsyncError(payments.error!, payments.stackTrace!);
      }
      if (!payments.hasValue || !categories.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData(
        spendingByMonth(payments.requireValue, {
          for (final c in categories.requireValue) c.id: c,
        }),
      );
    });
