import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/social_endpoints.dart';
import '../../../domain/entities/leaderboard.dart';
import '../../models/leaderboard_dto.dart';

class LeaderboardRemote {
  LeaderboardRemote(this._dio);

  final Dio _dio;

  Future<Leaderboard> get(String groupId, {String? month, String? tab}) =>
      guardApi(() async {
        final r = await _dio.get<Map<String, Object?>>(
          SocialEndpoints.leaderboard.path({'id': groupId}),
          queryParameters: {'month': ?month, 'tab': ?tab},
        );
        return LeaderboardDto.parse(r.data!);
      });
}
