import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/social_endpoints.dart';
import '../../../../../core/network/social_json.dart';
import '../../../domain/entities/friends.dart';
import '../../../domain/entities/user_summary.dart';
import '../../models/friends_dto.dart';

/// The friends routes (spec 13.4). Every call throws a `Failure` on error.
class FriendsRemote {
  FriendsRemote(this._dio);

  final Dio _dio;

  static const pageLimit = 50;

  /// Reads every page of a list route.
  Future<List<T>> _all<T>(
    String path,
    T Function(Map<String, Object?>) map, {
    Map<String, Object?> query = const {},
  }) => guardApi(() async {
    final out = <T>[];
    String? cursor;
    for (var guard = 0; guard < 100; guard++) {
      final r = await _dio.get<Map<String, Object?>>(
        path,
        queryParameters: {...query, 'limit': pageLimit, 'cursor': ?cursor},
      );
      out.addAll(SocialJson.items(r.data!).map(map));
      cursor = SocialJson.nextCursor(r.data!);
      if (cursor == null) break;
    }
    return out;
  });

  Future<List<Friend>> friends() =>
      _all(SocialEndpoints.listFriends.path(), FriendsDto.friend);

  Future<List<FriendRequest>> requests(RequestDirection d) => _all(
    SocialEndpoints.listFriendRequests.path(),
    FriendsDto.request,
    query: {'direction': d.wire},
  );

  Future<UserSummary?> search(String username) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.searchUsers.path(),
      queryParameters: {'username': username},
    );
    final items = SocialJson.items(r.data!);
    return items.isEmpty ? null : SocialJson.user(items.first);
  });

  Future<FriendRequest> create(Map<String, Object?> body) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.createFriendRequest.path(),
      data: body,
    );
    return FriendsDto.request(r.data!);
  });

  Future<FriendRequest> accept(String id) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.acceptFriendRequest.path({'id': id}),
    );
    return FriendsDto.request(r.data!);
  });

  Future<FriendRequest> decline(String id) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.declineFriendRequest.path({'id': id}),
    );
    return FriendsDto.request(r.data!);
  });

  Future<void> cancel(String id) => guardApi(() async {
    await _dio.delete<Object?>(
      SocialEndpoints.cancelFriendRequest.path({'id': id}),
    );
  });

  Future<void> removeFriend(String userId) => guardApi(() async {
    await _dio.delete<Object?>(
      SocialEndpoints.removeFriend.path({'userId': userId}),
    );
  });

  Future<List<BlockedUser>> blocks() =>
      _all(SocialEndpoints.listBlocks.path(), FriendsDto.block);

  Future<void> block(String userId) => guardApi(() async {
    await _dio.post<Object?>(
      SocialEndpoints.createBlock.path(),
      data: FriendsDto.createBlock(userId),
    );
  });

  Future<void> unblock(String userId) => guardApi(() async {
    await _dio.delete<Object?>(
      SocialEndpoints.removeBlock.path({'userId': userId}),
    );
  });

  Future<FriendCode> friendCode() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.friendCode.path(),
    );
    return FriendsDto.friendCode(r.data!);
  });
}
