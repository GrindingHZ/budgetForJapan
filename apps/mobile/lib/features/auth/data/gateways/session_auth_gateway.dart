import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_gateway.dart';
import '../../domain/repositories/session_repositories.dart';

/// The one [AuthGateway] the app uses: Clerk, plus the dev gateway in dev
/// builds. It remembers which one holds the session ([SessionStore.method]).
class SessionAuthGateway implements AuthGateway {
  SessionAuthGateway({
    required AuthGateway clerk,
    required AuthGateway? dev,
    required SessionStore store,
  }) : _clerk = clerk,
       _dev = dev,
       _store = store;

  final AuthGateway _clerk;
  final AuthGateway? _dev;
  final SessionStore _store;
  AuthGateway? _active;

  AuthGateway get _devOrThrow =>
      _dev ?? (throw const AuthException(AuthError.unsupported));

  @override
  Set<SignInOption> get options => {..._clerk.options, ...?_dev?.options};

  @override
  AuthSession? get current => _active?.current;

  @override
  Future<AuthSession?> restore() async {
    final method = await _store.method();
    final g = switch (method) {
      AuthMethod.clerk => _clerk,
      AuthMethod.dev => _dev,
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
  Future<List<DevUser>> devUsers() async => _devOrThrow.devUsers();

  @override
  Future<AuthSession> signInAsDevUser(String username) async {
    final dev = _devOrThrow;
    return _use(dev, dev.signInAsDevUser(username));
  }

  @override
  Future<String?> sessionToken({bool forceRefresh = false}) async =>
      _active?.sessionToken(forceRefresh: forceRefresh);

  @override
  String? get devUser => _active?.devUser;

  @override
  Future<void> signOut() async {
    final g = _active;
    _active = null;
    await _store.setMethod(null);
    await g?.signOut();
  }
}
