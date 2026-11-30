import '../entities/leaderboard.dart';

abstract interface class LeaderboardRepository {
  /// [month] is `YYYY-MM` (null: this MYT month); [tab] is a tab id (null:
  /// total). Members only (404 NOT_FOUND otherwise).
  Future<Leaderboard> leaderboard(String groupId, {String? month, String? tab});
}
