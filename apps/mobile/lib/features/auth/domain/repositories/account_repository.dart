import '../../../posts/domain/entities/post.dart';
import '../entities/me.dart';

/// The BoLui account on the server (GET/PATCH/DELETE /v1/me, username check).
/// Errors are `Failure`s; a server error is an `ApiFailure` with its code.
abstract interface class AccountRepository {
  Future<Me> me();

  /// PATCH /v1/me: any of the fields (BR-ACC-03/04/05, BR-PRV-01).
  Future<Me> update({
    String? username,
    String? displayName,
    String? consentVersion,
  });

  /// GET /v1/users/username-available (BR-ACC-03).
  Future<UsernameAvailability> usernameAvailable(String username);

  /// A pre-signed upload for a profile photo (413 PAYLOAD_TOO_LARGE over
  /// 5 MB).
  Future<PhotoUploadTicket> requestAvatarUpload({
    required String contentType,
    required int sizeBytes,
  });

  /// Uses the uploaded [photoKey] as my profile photo; the old one is deleted.
  Future<Me> setAvatar(String photoKey);

  /// Back to initials; the photo is deleted.
  Future<Me> removeAvatar();

  /// Developer options → Delete all data (POST /v1/me/reset): payments,
  /// posts, photos, friends, groups, insights and settings go on the server;
  /// the account (username, display name, consent) stays. Returns the
  /// profile as it is now.
  Future<Me> resetMyData();

  /// DELETE /v1/me (BR-ACC-08). The server deletes within 24 hours.
  Future<void> deleteAccount();
}
