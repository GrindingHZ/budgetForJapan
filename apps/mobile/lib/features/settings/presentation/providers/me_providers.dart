import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/utils/periods.dart';

/// Me: payments saved this MYT month, live.
final mePaymentsThisMonthProvider = StreamProvider.autoDispose<int>((ref) {
  final now = Myt.wall(ref.watch(clockProvider).now());
  final (start, end) = PeriodCalculator.rangeForMonth(now.year, now.month - 1);
  return ref
      .watch(paymentRepositoryProvider)
      .watchInRange(start, end)
      .map((ps) => ps.where((p) => !p.isDeleted).length);
});

/// Me: how many friends; null when signed out or not loaded.
final meFriendsCountProvider = FutureProvider.autoDispose<int?>((ref) async {
  if (!ref.watch(onlineFeaturesEnabledProvider)) return null;
  try {
    return (await ref.watch(friendsRepositoryProvider).friends()).length;
  } catch (_) {
    return null;
  }
});

/// Me: how many groups; null when signed out or not loaded.
final meGroupsCountProvider = Provider.autoDispose<int?>((ref) {
  if (!ref.watch(onlineFeaturesEnabledProvider)) return null;
  return ref.watch(myGroupsProvider).value?.length;
});
