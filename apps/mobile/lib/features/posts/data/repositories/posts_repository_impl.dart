import '../../domain/entities/post.dart';
import '../../domain/repositories/posts_repository.dart';
import '../datasources/remote/posts_remote.dart';
import '../models/posts_dto.dart';

class PostsRepositoryImpl implements PostsRepository {
  PostsRepositoryImpl(this._remote);

  final PostsRemote _remote;

  @override
  Future<Post> create({
    required String id,
    required String paymentId,
    String? caption,
    String? photoKey,
    required PostAudience audience,
  }) => _remote.create(
    PostsDto.create(
      id: id,
      paymentId: paymentId,
      caption: caption,
      photoKey: photoKey,
      audience: audience,
    ),
  );

  @override
  Future<FeedPage> feed({String? cursor, int limit = 20}) =>
      _remote.feed(cursor: cursor, limit: limit);

  @override
  Future<FeedPage> myPosts(
    MyPostsState state, {
    String? cursor,
    int limit = 20,
  }) => _remote.myPosts(state, cursor: cursor, limit: limit);

  @override
  Future<Post> post(String id) => _remote.get(id);

  @override
  Future<void> delete(String id) => _remote.delete(id);

  @override
  Future<ReactionState> react(String postId, ReactionKind kind) =>
      _remote.react(postId, kind);

  @override
  Future<ReactionState> removeReaction(String postId) =>
      _remote.removeReaction(postId);

  @override
  Future<List<Reactor>> reactors(String postId) => _remote.reactors(postId);

  @override
  Future<PhotoUploadTicket> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) => _remote.photoUpload(contentType, sizeBytes);
}
