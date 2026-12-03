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
  /// Each call starts over: a session or attempt an earlier, abandoned flow
  /// left on the client is dropped first.
  Future<void> startEmailCode(String email);

  /// Check the email code. Throws [ClerkCallError].
  Future<void> attemptEmailCode(String code);

  /// Ends the session on the server and clears the client's sign-in state.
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

  /// Ends the Clerk session on the server while the client token is still
  /// held (the SDK's signOut drops the token before its DELETE /client, so
  /// the session would stay alive there), then drops the local client.
  Future<void> _endSession() async {
    final session = _a.session;
    if (session != null) {
      try {
        await _a.signOutOf(session);
      } on clerk.ClerkError {
        // Gone already; the local sign-out below still runs.
      }
    }
    await _a.signOut();
  }

  /// Each code request starts on a clean client: no session of an abandoned
  /// sign-up and no sign-in or sign-up object of an earlier attempt, which
  /// the SDK would otherwise reuse for the new email.
  Future<void> _startOver() async {
    _signingUp = false;
    if (_a.isSignedIn) await _endSession();
    if (_a.signIn != null || _a.signUp != null) await _a.resetClient();
  }

  @override
  Future<void> startEmailCode(String email) => _call(() async {
    await _startOver();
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
    if (_a.isSignedIn) return;
    final signUp = _a.signUp;
    if (_signingUp && signUp?.status == clerk.Status.missingRequirements) {
      // The code was right, but the instance asks for more than an email
      // (for example a username); the detail tells support what.
      throw ClerkCallError([
        'sign_up:${signUp!.status.name}',
        for (final f in signUp.missingFields) 'missing:${f.name}',
      ]);
    }
    throw const ClerkCallError(['form_code_incorrect']);
  });

  @override
  Future<void> signOut() => _call(() async {
    _signingUp = false;
    if (_auth != null) await _endSession();
  });
}
