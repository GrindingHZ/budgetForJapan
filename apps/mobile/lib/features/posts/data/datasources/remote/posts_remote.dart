import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/social_endpoints.dart';
import '../../../../../core/network/social_json.dart';
import '../../../domain/entities/post.dart';
import '../../models/posts_dto.dart';

/// The posts, feed, reactions and media routes (spec 13.4).
class PostsRemote {
  PostsRemote(this._dio);

  final Dio _dio;

  Future<Post> create(Map<String, Object?> body) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.createPost.path(),
      data: body,
      // TR-API-02: the client id makes it safe to send again.
      options: Options(extra: {ApiExtra.idempotent: true}),
    );
    return PostsDto.post(r.data!);
  });

  Future<FeedPage> feed({String? cursor, int limit = 20}) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.feed.path(),
      queryParameters: {'limit': limit, 'cursor': ?cursor},
    );
    return FeedPage(
      SocialJson.items(r.data!).map(PostsDto.post).toList(),
      SocialJson.nextCursor(r.data!),
    );
  });

  /// GET /v1/me/posts?state=: my own posts, newest first, same paging as
  /// the feed.
  Future<FeedPage> myPosts(
    MyPostsState state, {
    String? cursor,
    int limit = 20,
  }) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.myPosts.path(),
      queryParameters: {'state': state.wire, 'limit': limit, 'cursor': ?cursor},
    );
    return FeedPage(
      SocialJson.items(r.data!).map(PostsDto.post).toList(),
      SocialJson.nextCursor(r.data!),
    );
  });

  Future<Post> get(String id) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.getPost.path({'id': id}),
    );
    return PostsDto.post(r.data!);
  });

  Future<void> delete(String id) => guardApi(() async {
    await _dio.delete<Object?>(SocialEndpoints.deletePost.path({'id': id}));
  });

  Future<ReactionState> react(String id, ReactionKind kind) =>
      guardApi(() async {
        final r = await _dio.put<Map<String, Object?>>(
          SocialEndpoints.putReaction.path({'id': id}),
          data: PostsDto.putReaction(kind),
        );
        return PostsDto.reactionState(r.data!);
      });

  Future<ReactionState> removeReaction(String id) => guardApi(() async {
    final r = await _dio.delete<Map<String, Object?>>(
      SocialEndpoints.deleteReaction.path({'id': id}),
    );
    return PostsDto.reactionState(r.data!);
  });

  Future<List<Reactor>> reactors(String id) => guardApi(() async {
    final out = <Reactor>[];
    String? cursor;
    for (var guard = 0; guard < 20; guard++) {
      final r = await _dio.get<Map<String, Object?>>(
        SocialEndpoints.reactors.path({'id': id}),
        queryParameters: {'limit': 50, 'cursor': ?cursor},
      );
      for (final j in SocialJson.items(r.data!)) {
        final x = PostsDto.reactor(j);
        if (x != null) out.add(x);
      }
      cursor = SocialJson.nextCursor(r.data!);
      if (cursor == null) break;
    }
    return out;
  });

  Future<PhotoUploadTicket> photoUpload(String contentType, int size) =>
      guardApi(() async {
        final r = await _dio.post<Map<String, Object?>>(
          SocialEndpoints.postPhotoUpload.path(),
          data: PostsDto.uploadRequest(contentType, size),
        );
        return PostsDto.ticket(r.data!);
      });
}
