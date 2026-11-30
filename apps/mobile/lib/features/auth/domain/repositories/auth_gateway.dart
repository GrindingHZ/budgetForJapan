import '../entities/auth_session.dart';

/// The ways the sign-in screen can offer (BR-ACC-02, TR-AUT-02).
enum SignInOption { google, emailCode, devUser }

/// An OAuth sign-in to show in an in-app browser: load [authorizeUrl] and
/// stop at the first navigation that starts with [redirectPrefix].
class OAuthRequest {
  const OAuthRequest({
    required this.authorizeUrl,
    required this.redirectPrefix,
    this.userAgent,
  });

  final Uri authorizeUrl;
  final String redirectPrefix;
  final String? userAgent;
}

/// Why a sign-in step failed. Screens show their own text per reason.
enum AuthError {
  /// No Clerk publishable key in this build (CLERK_PUBLISHABLE_KEY empty).
  notConfigured,

  /// The option is not part of this gateway (for example dev sign-in in prod).
  unsupported,

  /// Wrong or expired one-time code.
  codeInvalid,

  /// The user closed the browser.
  cancelled,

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
/// Clerk SDK (beta) can be swapped. Implementations: ClerkAuthGateway
/// (data/gateways) and DevAuthGateway (lib/dev, dev builds only).
abstract interface class AuthGateway {
  /// The options this gateway can offer now.
  Set<SignInOption> get options;

  /// Starts the provider and returns the session kept from the last run.
  Future<AuthSession?> restore();

  /// The current session, if any.
  AuthSession? get current;

  /// BR-ACC-02: email + one-time code. Sends the code.
  Future<void> sendEmailCode(String email);

  /// Checks the code; signed in on success. Throws [AuthException].
  Future<AuthSession> verifyEmailCode(String code);

  /// BR-ACC-02: Google. The caller shows [OAuthRequest] in a browser and
  /// passes the redirect it stopped at to [completeGoogleSignIn].
  Future<OAuthRequest> beginGoogleSignIn();

  Future<AuthSession> completeGoogleSignIn(Uri redirect);

  /// TR-AUT-02 (dev builds): the seeded users of a dev server.
  Future<List<DevUser>> devUsers();

  Future<AuthSession> signInAsDevUser(String username);

  /// TR-AUT-01: a fresh session token for `Authorization: Bearer` (Clerk
  /// tokens live about 60 s). Null for a dev session or when signed out.
  Future<String?> sessionToken({bool forceRefresh = false});

  /// The X-Dev-User value of a dev session, else null.
  String? get devUser;

  /// Ends the provider session. Local data stays (BR-ACC-07).
  Future<void> signOut();
}
