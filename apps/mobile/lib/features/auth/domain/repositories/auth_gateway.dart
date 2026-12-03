import '../entities/auth_session.dart';

/// Why a sign-in step failed. Screens show their own text per reason.
enum AuthError {
  /// No Clerk publishable key in this build (CLERK_PUBLISHABLE_KEY empty).
  notConfigured,

  /// Wrong or expired one-time code.
  codeInvalid,

  /// No connection to the auth provider.
  network,

  /// Anything else the provider reported.
  failed,
}

class AuthException implements Exception {
  const AuthException(this.error, [this.detail = '']);

  final AuthError error;
  final String detail;

  @override
  String toString() =>
      'AuthException(${error.name}${detail.isEmpty ? '' : ': $detail'})';
}

/// TR-AUT-01 / Appendix F: sign-in is wrapped behind this interface so the
/// Clerk SDK (beta) can be swapped.
abstract interface class AuthGateway {
  /// False when this build has no Clerk publishable key: sign-in is off.
  bool get configured;

  /// Starts the provider and returns the session kept from the last run.
  Future<AuthSession?> restore();

  /// The current session, if any.
  AuthSession? get current;

  /// BR-ACC-02: email + one-time code. Sends the code.
  Future<void> sendEmailCode(String email);

  /// Checks the code; signed in on success. Throws [AuthException].
  Future<AuthSession> verifyEmailCode(String code);

  /// TR-AUT-01: a fresh session token for `Authorization: Bearer` (Clerk
  /// tokens live about 60 s). Null when signed out.
  Future<String?> sessionToken({bool forceRefresh = false});

  /// Ends the provider session. Local data stays (BR-ACC-07).
  Future<void> signOut();
}
