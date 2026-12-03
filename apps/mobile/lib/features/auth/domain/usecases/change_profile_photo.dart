import '../../../../core/error/failure.dart';
import '../../../posts/domain/entities/post.dart';
import '../../../posts/domain/repositories/posts_repository.dart';
import '../../../posts/domain/usecases/share_payment.dart';
import '../entities/me.dart';
import '../repositories/account_repository.dart';

/// Profile photo, the same way as a post photo (TR-MED-01):
/// 1. a pre-signed PUT for the prepared square photo;
/// 2. the bytes go to storage;
/// 3. PUT /v1/me/avatar saves it and the server deletes the old one.
class ChangeProfilePhoto {
  ChangeProfilePhoto({
    required AccountRepository account,
    required PhotoUploader uploader,
  }) : _account = account,
       _uploader = uploader;

  final AccountRepository _account;
  final PhotoUploader _uploader;

  /// Returns the profile with the new photo. A storage failure is a
  /// [NetworkFailure] with code [SharePayment.photoUploadFailed].
  Future<Me> call(PreparedPhoto photo) async {
    final ticket = await _account.requestAvatarUpload(
      contentType: photo.contentType,
      sizeBytes: photo.sizeBytes,
    );
    try {
      await _uploader.upload(ticket, photo);
    } on ApiFailure catch (f) {
      // The storage's own answer, not the API's.
      throw NetworkFailure(
        'avatar upload: ${f.statusCode}',
        statusCode: f.statusCode,
        code: SharePayment.photoUploadFailed,
      );
    }
    return _account.setAvatar(ticket.key);
  }
}
