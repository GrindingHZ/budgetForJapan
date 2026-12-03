import '../entities/post.dart';

/// The posts, feed, reactions and photo routes (spec 13.4). Every call throws
/// a `Failure` on error.
abstract interface class PostsRepository {
  /// POST /v1/posts with a client UUID v7 [id] (retry-safe).
  Future<Post> create({
    required String id,
    required String paymentId,
    String? caption,
    String? photoKey,
    required PostAudience audience,
  });

  Future<FeedPage> feed({String? cursor, int limit = 20});

  /// My own posts, newest first, each with its audience (same paging as the
  /// feed): [MyPostsState.live] (under 24 hours) or the archive.
  Future<FeedPage> myPosts(
    MyPostsState state, {
    String? cursor,
    int limit = 20,
  });

  /// 404 NOT_FOUND when the viewer may not see it (TR-FED-03).
  Future<Post> post(String id);

  /// Author only.
  Future<void> delete(String id);

  /// Sets or replaces my reaction (BR-REA-01).
  Future<ReactionState> react(String postId, ReactionKind kind);

  Future<ReactionState> removeReaction(String postId);

  /// Author only (403 FORBIDDEN for other viewers).
  Future<List<Reactor>> reactors(String postId);

  /// A pre-signed upload for one photo (413 PAYLOAD_TOO_LARGE over 5 MB).
  Future<PhotoUploadTicket> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  });
}

/// Sends a photo to its pre-signed URL (storage, not the BoLui API).
abstract interface class PhotoUploader {
  Future<void> upload(PhotoUploadTicket ticket, PreparedPhoto photo);
}

/// Shrinks a picked photo (BR-PST-03): at most 1600 px on the long side,
/// JPEG, at most 5 MB.
abstract interface class PhotoProcessor {
  /// [path] is the picked file. Throws a ValidationFailure when it cannot be
  /// made small enough or is not an image.
  Future<PreparedPhoto> prepare(String path);

  /// A profile photo: the centre square of [path], at most
  /// `ShareRules.avatarEdge` px, JPEG, at most 5 MB. Throws like [prepare].
  Future<PreparedPhoto> prepareAvatar(String path);
}

/// The posts made from each payment on this phone, for BR-PST-05 ("Also
/// delete the post?" when the payment is deleted).
abstract interface class PostLinksRepository {
  Future<List<String>> postIdsOf(String paymentId);

  Future<void> add(String paymentId, String postId);

  /// Forgets [postId] wherever it is.
  Future<void> removePost(String postId);

  Future<void> removePayment(String paymentId);

  /// Forgets every link (BR-ACC-07 "Remove").
  Future<void> clear();
}

/// Pushes the outbox now (sync engine). True when the push ran without error.
abstract interface class PaymentPusher {
  Future<bool> pushNow();

  /// True when the server has the current version of the payment.
  Future<bool> isSynced(String paymentId);
}
