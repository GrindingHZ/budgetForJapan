import '../../../../core/error/failure.dart';
import '../entities/post.dart';
import '../repositories/posts_repository.dart';
import '../rules/share_rules.dart';

/// The contract code the server answers when it has no copy of the payment
/// yet (409, BR-PST-01 / TC-PST-02).
const _paymentNotSynced = 'PAYMENT_NOT_SYNCED';

/// What the Share sheet posts.
class ShareRequest {
  const ShareRequest({
    required this.postId,
    required this.paymentId,
    required this.ownTransfer,
    required this.audience,
    this.caption = '',
    this.photo,
    this.uploadedPhotoKey,
  });

  /// A UUID v7 made once per draft, so a second tap is the same post
  /// (TR-API-02, retry-safe).
  final String postId;
  final String paymentId;
  final bool ownTransfer;
  final PostAudience audience;
  final String caption;
  final PreparedPhoto? photo;

  /// The key of [photo] when an earlier try already uploaded it.
  final String? uploadedPhotoKey;
}

/// Share a payment as a post (BR-PST-01..04, TC-PST-02):
/// 1. the payment is pushed first when the server may not have it;
/// 2. the photo goes to its pre-signed URL (TR-MED-01);
/// 3. POST /v1/posts; on PAYMENT_NOT_SYNCED it pushes again and retries once.
class SharePayment {
  /// [NetworkFailure.code] when the photo could not be put in storage.
  static const photoUploadFailed = 'PHOTO_UPLOAD_FAILED';

  SharePayment({
    required PostsRepository posts,
    required PhotoUploader uploader,
    required PaymentPusher pusher,
    required PostLinksRepository links,
  }) : _posts = posts,
       _uploader = uploader,
       _pusher = pusher,
       _links = links;

  final PostsRepository _posts;
  final PhotoUploader _uploader;
  final PaymentPusher _pusher;
  final PostLinksRepository _links;

  /// [onPhotoUploaded] gets the photo key as soon as the upload is done, so
  /// a retry of the same draft does not upload it again.
  Future<Post> call(
    ShareRequest r, {
    void Function(String photoKey)? onPhotoUploaded,
  }) async {
    final issues = ShareRules.issues(
      ownTransfer: r.ownTransfer,
      audience: r.audience,
      caption: r.caption,
      photoBytes: r.photo?.sizeBytes,
    );
    if (issues.isNotEmpty) throw ValidationFailure(issues.first.name);

    if (!await _pusher.isSynced(r.paymentId)) await _pusher.pushNow();

    var photoKey = r.uploadedPhotoKey;
    final photo = r.photo;
    if (photo != null && photoKey == null) {
      final ticket = await _posts.requestPhotoUpload(
        contentType: photo.contentType,
        sizeBytes: photo.sizeBytes,
      );
      try {
        await _uploader.upload(ticket, photo);
      } on ApiFailure catch (f) {
        // The storage's own answer, not the API's: a 404 here is a missing
        // bucket or a wrong storage endpoint, never a missing post.
        throw NetworkFailure(
          'photo upload: ${f.statusCode}',
          statusCode: f.statusCode,
          code: photoUploadFailed,
        );
      }
      photoKey = ticket.key;
      onPhotoUploaded?.call(photoKey);
    }

    final caption = r.caption.trim();
    Future<Post> create() => _posts.create(
      id: r.postId,
      paymentId: r.paymentId,
      caption: caption.isEmpty ? null : caption,
      photoKey: photoKey,
      audience: r.audience,
    );

    Post post;
    try {
      post = await create();
    } on ApiFailure catch (f) {
      if (f.code != _paymentNotSynced) rethrow;
      await _pusher.pushNow();
      post = await create();
    }
    await _links.add(r.paymentId, post.id);
    return post;
  }
}
