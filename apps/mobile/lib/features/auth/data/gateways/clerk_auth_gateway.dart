import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_gateway.dart';
import 'clerk_client.dart';

/// TR-AUT-01: Google and email-code sign-in through Clerk (clerk_flutter,
/// ADR 0016). With no publishable key in the build every option reports
/// [AuthError.notConfigured].
class ClerkAuthGateway implements AuthGateway {
  ClerkAuthGateway({required String publishableKey, ClerkClient? client})
    : _configured = publishableKey.isNotEmpty,
      _client = client ?? SdkClerkClient(publishableKey);

  final bool _configured;
  final ClerkClient _client;
  bool _initialized = false;
  AuthSession? _current;

  @override
  Set<SignInOption> get options =>
      _configured ? {SignInOption.google, SignInOption.emailCode} : const {};

  void _need() {
    if (!_configured) throw const AuthException(AuthError.notConfigured);
  }

  Future<void> _init() async {
    _need();
    if (_initialized) return;
    await _map(_client.initialize);
    _initialized = true;
  }

  static Future<T> _map<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on AuthException {
      rethrow;
    } on ClerkCallError catch (e) {
      if (e.has('form_code_incorrect') ||
          e.has('verification_failed') ||
          e.has('verification_expired')) {
        throw AuthException(AuthError.codeInvalid, e.codes.join(','));
      }
      throw AuthException(AuthError.failed, e.codes.join(','));
    } catch (e) {
      throw AuthException(AuthError.network, e.runtimeType.toString());
    }
  }

  AuthSession? _session() {
    final id = _client.userId;
    if (id == null) return null;
    return AuthSession(
      method: AuthMethod.clerk,
      subject: id,
      email: _client.email,
      firstName: _client.firstName,
    );
  }

  AuthSession _signedIn() {
    final s = _session();
    if (s == null) throw const AuthException(AuthError.failed, 'no user');
    return _current = s;
  }

  @override
  AuthSession? get current => _current;

  @override
  Future<AuthSession?> restore() async {
    if (!_configured) return null;
    try {
      await _init();
    } on AuthException {
      return null;
    }
    return _current = _session();
  }

  @override
  Future<void> sendEmailCode(String email) async {
    await _init();
    await _map(() => _client.startEmailCode(email.trim()));
  }

  @override
  Future<AuthSession> verifyEmailCode(String code) async {
    await _init();
    await _map(() => _client.attemptEmailCode(code.trim()));
    return _signedIn();
  }

  @override
  Future<OAuthRequest> beginGoogleSignIn() async {
    await _init();
    final url = await _map(_client.startGoogle);
    return OAuthRequest(
      authorizeUrl: url,
      redirectPrefix: _client.oauthRedirectPrefix,
      userAgent: _client.oauthUserAgent,
    );
  }

  @override
  Future<AuthSession> completeGoogleSignIn(Uri redirect) async {
    await _init();
    await _map(() => _client.completeGoogle(redirect));
    return _signedIn();
  }

  @override
  Future<List<DevUser>> devUsers() async =>
      throw const AuthException(AuthError.unsupported);

  @override
  Future<AuthSession> signInAsDevUser(String username) async =>
      throw const AuthException(AuthError.unsupported);

  @override
  Future<String?> sessionToken({bool forceRefresh = false}) async {
    if (!_configured || _current == null) return null;
    await _init();
    return _map(() => _client.sessionToken(forceRefresh: forceRefresh));
  }

  @override
  String? get devUser => null;

  @override
  Future<void> signOut() async {
    _current = null;
    if (!_configured || !_initialized) return;
    try {
      await _client.signOut();
    } catch (_) {
      // Signed out locally either way (BR-ACC-07).
    }
  }
}
