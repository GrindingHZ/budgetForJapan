import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/domain/entities/auth_session.dart';
import '../features/auth/domain/repositories/auth_gateway.dart';

/// TR-AUT-02: "Sign in as a seeded user" for the dev flavor. Works only
/// against a server with AUTH_MODE=dev; every request then sends
/// `X-Dev-User: <username>`.
///
/// Dev-only code lives in lib/dev/. It is reached only through
/// `devAuthGatewayFactory` (lib/dev/dev_only.dart), which is referenced
/// behind the compile-time constant `Env.isDevBuild`. A staging or prod build
/// (ENV_NAME != dev) folds that branch away, so the AOT compiler tree-shakes
/// this class out of the app (checked in the release build, see
/// docs/adr/0016-clerk-flutter.md).
class DevAuthGateway implements AuthGateway {
  DevAuthGateway({
    required SharedPreferencesAsync prefs,
    required Future<List<DevUser>> Function() listUsers,
  }) : _prefs = prefs,
       _listUsers = listUsers;

  static const usernameKey = 'bolui.devAuth.username';

  final SharedPreferencesAsync _prefs;
  final Future<List<DevUser>> Function() _listUsers;
  AuthSession? _current;

  @override
  Set<SignInOption> get options => const {SignInOption.devUser};

  @override
  AuthSession? get current => _current;

  @override
  Future<AuthSession?> restore() async {
    final u = await _prefs.getString(usernameKey);
    return _current = u == null
        ? null
        : AuthSession(method: AuthMethod.dev, subject: u);
  }

  @override
  Future<List<DevUser>> devUsers() => _listUsers();

  @override
  Future<AuthSession> signInAsDevUser(String username) async {
    await _prefs.setString(usernameKey, username);
    return _current = AuthSession(method: AuthMethod.dev, subject: username);
  }

  @override
  String? get devUser => _current?.subject;

  @override
  Future<String?> sessionToken({bool forceRefresh = false}) async => null;

  @override
  Future<void> signOut() async {
    _current = null;
    await _prefs.remove(usernameKey);
  }

  @override
  Future<void> sendEmailCode(String email) async =>
      throw const AuthException(AuthError.unsupported);

  @override
  Future<AuthSession> verifyEmailCode(String code) async =>
      throw const AuthException(AuthError.unsupported);

  @override
  Future<OAuthRequest> beginGoogleSignIn() async =>
      throw const AuthException(AuthError.unsupported);

  @override
  Future<AuthSession> completeGoogleSignIn(Uri redirect) async =>
      throw const AuthException(AuthError.unsupported);
}
