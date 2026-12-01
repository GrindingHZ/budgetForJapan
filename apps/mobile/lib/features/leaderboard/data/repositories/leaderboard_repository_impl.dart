import '../../domain/entities/leaderboard.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../datasources/remote/leaderboard_remote.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  LeaderboardRepositoryImpl(this._remote);

  final LeaderboardRemote _remote;

  @override
  Future<Leaderboard> leaderboard(
    String groupId, {
    String? month,
    String? tab,
  }) => _remote.get(groupId, month: month, tab: tab);
}
