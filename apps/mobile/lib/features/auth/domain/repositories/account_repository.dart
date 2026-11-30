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

  /// DELETE /v1/me (BR-ACC-08). The server deletes within 24 hours.
  Future<void> deleteAccount();
}
