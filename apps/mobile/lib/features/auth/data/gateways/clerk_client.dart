import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';

/// The part of the Clerk SDK the gateway uses. [SdkClerkClient] is the real
/// one (clerk_flutter, beta); tests pass a fake, so ClerkAuthGateway is
/// unit-tested without Clerk keys (BRIEF: no Clerk keys exist yet).
abstract interface class ClerkClient {
  Future<void> initialize();

  String? get userId;
  String? get email;
  String? get firstName;

  /// Clerk server error codes of the last failed call (for example
  /// `form_identifier_not_found`, `form_code_incorrect`).
  Future<String> sessionToken({bool forceRefresh = false});

  /// Sign in (or sign up when the email is new) and send the email code.
  Future<void> startEmailCode(String email);

  /// Check the email code. Throws [ClerkCallError].
  Future<void> attemptEmailCode(String code);

  /// Start Google OAuth; the URL to open.
  Future<Uri> startGoogle();

  /// The redirect the in-app browser stops at.
  String get oauthRedirectPrefix;
  String get oauthUserAgent;

  Future<void> completeGoogle(Uri redirect);

  Future<void> signOut();
}

/// A failed Clerk call with the server error codes.
class ClerkCallError implements Exception {
  const ClerkCallError(this.codes, [this.message = '']);

  final List<String> codes;
  final String message;

  bool has(String code) => codes.contains(code);

  @override
  String toString() => 'ClerkCallError($codes)';
}

/// The clerk_flutter SDK ([ClerkAuthState], a [clerk.Auth]).
class SdkClerkClient implements ClerkClient {
  SdkClerkClient(this.publishableKey);

  final String publishableKey;
  ClerkAuthState? _auth;
  bool _signingUp = false;

  ClerkAuthState get _a =>
      _auth ?? (throw StateError('ClerkClient.initialize first'));

  @override
  Future<void> initialize() async {
    _auth ??= await _call(
      () => ClerkAuthState.create(
        config: ClerkAuthConfig(publishableKey: publishableKey),
      ),
    );
  }

  static List<String> _serverCodes(clerk.ClerkError e) => [
    for (final x in e.errors?.errors ?? const []) ?x.code,
  ];

  static Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on clerk.ClerkError catch (e) {
      throw ClerkCallError([..._serverCodes(e), e.code.name], e.toString());
    }
  }

  @override
  String? get userId => _auth?.user?.id;

  @override
  String? get email => _auth?.user?.email;

  @override
  String? get firstName => _auth?.user?.firstName;

  @override
  Future<String> sessionToken({bool forceRefresh = false}) => _call(() async {
    if (forceRefresh) await _a.refreshClient();
    return (await _a.sessionToken()).jwt;
  });

  @override
  Future<void> startEmailCode(String email) => _call(() async {
    _signingUp = false;
    try {
      await _a.attemptSignIn(
        strategy: clerk.Strategy.emailCode,
        identifier: email,
      );
    } on clerk.ClerkError catch (e) {
      final notFound = _serverCodes(e).contains('form_identifier_not_found');
      if (!notFound) rethrow;
      // A new email: Clerk signs it up with the same one-time code.
      _signingUp = true;
      await _a.attemptSignUp(
        strategy: clerk.Strategy.emailCode,
        emailAddress: email,
      );
    }
  });

  @override
  Future<void> attemptEmailCode(String code) => _call(() async {
    if (_signingUp) {
      await _a.attemptSignUp(strategy: clerk.Strategy.emailCode, code: code);
    } else {
      await _a.attemptSignIn(strategy: clerk.Strategy.emailCode, code: code);
    }
    if (!_a.isSignedIn) {
      throw const ClerkCallError(['form_code_incorrect']);
    }
  });

  @override
  String get oauthRedirectPrefix => clerk.ClerkConstants.oauthRedirect;

  @override
  String get oauthUserAgent => clerk.ClerkConstants.userAgent;

  @override
  Future<Uri> startGoogle() => _call(() async {
    await _a.oauthSignIn(strategy: clerk.Strategy.oauthGoogle, redirect: null);
    final url = _a
        .client
        .signIn
        ?.firstFactorVerification
        ?.externalVerificationRedirectUrl;
    if (url == null) throw const ClerkCallError(['no_redirect_url']);
    return Uri.parse(url);
  });

  @override
  Future<void> completeGoogle(Uri redirect) => _call(() async {
    await _a.parseDeepLink(redirect);
    if (!_a.isSignedIn) {
      // A Google account Clerk has never seen comes back "transferable"
      // instead of signed in; transferring turns it into a sign-up.
      // transfer() does nothing when there is nothing to transfer.
      await _a.refreshClient();
      if (!_a.isSignedIn) await _a.transfer();
    }
    if (!_a.isSignedIn) {
      throw ClerkCallError([
        'oauth_not_completed',
        'sign_in:${_a.signIn?.status.name ?? '-'}',
        'sign_up:${_a.signUp?.status.name ?? '-'}',
        for (final f in _a.signUp?.missingFields ?? const [])
          'missing:${f.name}',
      ]);
    }
  });

  @override
  Future<void> signOut() => _call(() async {
    if (_auth != null) await _a.signOut();
  });
}
