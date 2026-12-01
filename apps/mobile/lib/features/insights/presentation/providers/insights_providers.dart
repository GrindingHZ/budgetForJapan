import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/periods.dart';
import '../../../../dev/dev_only.dart';
import '../../data/datasources/remote/insights_remote.dart';
import '../../domain/entities/insight.dart';
import '../../domain/repositories/insights_repository.dart';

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
}

final insightsListProvider =
    AsyncNotifierProvider<InsightsListController, InsightsListState>(
      InsightsListController.new,
    );

/// One month: the stored summary with the live facts (BR-INS-05/06). Read
/// again on open, so edits made since are reflected (TC-INS-07).
final insightProvider = FutureProvider.autoDispose.family<Insight, String>(
  (ref, month) => ref.watch(insightsRepositoryProvider).month(month),
);

/// The month the dev "Generate now" on the list builds: last MYT month.
final previousMonthProvider = Provider<String>(
  (ref) => YearMonth.ofInstant(
    ref.watch(clockProvider).now(),
  ).plusMonths(-1).toString(),
);

/// Dev builds only (E2E-10): runs the insight job for [month] now. A test
/// overrides it; staging and prod builds get null and show no action.
final devInsightGeneratorProvider =
    Provider<Future<GenerateResult> Function(String month)?>((ref) {
      if (Env.isDevBuild) {
        final dio = ref.watch(apiDioProvider);
        return (month) => devGenerateInsight(dio, month);
      }
      return null;
    });
