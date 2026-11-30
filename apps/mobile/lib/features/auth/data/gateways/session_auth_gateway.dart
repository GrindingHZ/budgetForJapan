import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_gateway.dart';
import '../../domain/repositories/session_repositories.dart';

/// The one [AuthGateway] the app uses. It wraps Clerk and records the sign-in
/// in [SessionStore.method], so a session is restored only after an explicit
/// sign-in in this app.
class SessionAuthGateway implements AuthGateway {
  SessionAuthGateway({required AuthGateway clerk, required SessionStore store})
    : _clerk = clerk,
      _store = store;

  final AuthGateway _clerk;
  final SessionStore _store;
  AuthGateway? _active;

  @override
  Set<SignInOption> get options => _clerk.options;

  @override
  AuthSession? get current => _active?.current;

  @override
  Future<AuthSession?> restore() async {
    final g = switch (await _store.method()) {
      AuthMethod.clerk => _clerk,
      null => null,
    };
    if (g == null) return null;
    final s = await g.restore();
    _active = s == null ? null : g;
    return s;
  }

  Future<AuthSession> _use(AuthGateway g, Future<AuthSession> f) async {
    final s = await f;
    _active = g;
    await _store.setMethod(s.method);
    return s;
  }

  @override
  Future<void> sendEmailCode(String email) => _clerk.sendEmailCode(email);

  @override
  Future<AuthSession> verifyEmailCode(String code) =>
      _use(_clerk, _clerk.verifyEmailCode(code));

  @override
  Future<OAuthRequest> beginGoogleSignIn() => _clerk.beginGoogleSignIn();

  @override
  Future<AuthSession> completeGoogleSignIn(Uri redirect) =>
      _use(_clerk, _clerk.completeGoogleSignIn(redirect));

  @override
  Future<String?> sessionToken({bool forceRefresh = false}) async =>
      _active?.sessionToken(forceRefresh: forceRefresh);

  @override
  Future<void> signOut() async {
    final g = _active;
    _active = null;
    await _store.setMethod(null);
    await g?.signOut();
  }
}
