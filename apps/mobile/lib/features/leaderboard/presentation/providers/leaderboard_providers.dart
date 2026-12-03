import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/social.dart';
import '../../domain/entities/leaderboard.dart';
import 'leaderboard_view_model.dart';

/// (groupId, month `YYYY-MM`, tab id).
typedef LeaderboardQuery = (String, String, String);

/// One leaderboard page (section 8).
final leaderboardProvider = FutureProvider.autoDispose
    .family<Leaderboard, LeaderboardQuery>((ref, q) {
      final (groupId, month, tab) = q;
      return ref
          .watch(leaderboardRepositoryProvider)
          .leaderboard(groupId, month: month, tab: tab);
    });

/// The months of the picker (current "so far" first).
final leaderboardMonthsProvider = Provider<List<LeaderboardMonth>>((ref) {
  ref.watch(calendarMonthProvider);
  return LeaderboardViewModel.months(ref.watch(clockProvider).now());
});
