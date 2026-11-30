import 'package:decimal/decimal.dart';

import '../../../friends/domain/entities/user_summary.dart';

/// A leaderboard tab: Total, then one per default Spent category except
/// Savings (BR-LB-05).
class LeaderboardTab {
  const LeaderboardTab({required this.id, required this.name, this.colorHex});

  static const totalId = 'total';

  final String id;
  final String name;
  final String? colorHex;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.user,
    required this.rank,
    required this.ranked,
    required this.total,
    required this.isMe,
  });

  final UserSummary user;

  /// Null for unranked members (BR-LB-04).
  final int? rank;
  final bool ranked;
  final Decimal total;
  final bool isMe;
}

/// One group's leaderboard for one MYT month and tab (section 8).
class Leaderboard {
  const Leaderboard({
    required this.groupId,
    required this.groupName,
    required this.month,
    required this.isCurrentMonth,
    required this.tab,
    required this.tabs,
    required this.entries,
  });

  final String groupId;
  final String groupName;

  /// `YYYY-MM`.
  final String month;

  /// BR-LB-01: the current month is "so far".
  final bool isCurrentMonth;
  final String tab;
  final List<LeaderboardTab> tabs;
  final List<LeaderboardEntry> entries;
}
