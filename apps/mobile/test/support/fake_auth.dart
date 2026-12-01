import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/auth/domain/entities/me.dart';
import 'package:bolui/features/auth/domain/repositories/account_repository.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/domain/repositories/session_repositories.dart';

Me testMe({
  String id = 'user-1',
  String? username,
  String displayName = 'Mei Ling',
  bool needsConsent = true,
  bool? needsUsername,
  DateTime? usernameChangeAllowedAt,
}) => Me(
  id: id,
  username: username,
  displayName: displayName,
  email: 'mei@example.com',
  usernameChangeAllowedAt: usernameChangeAllowedAt,
  consentVersion: needsConsent ? null : '1',
  currentConsentVersion: '1',
  needsUsername: needsUsername ?? username == null,
  needsConsent: needsConsent,
  friendCode: 'K7Q2MZ9D',
  deleting: false,
);

/// A gateway with every option; sign-ins succeed unless [failWith] is set.
class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({this.restored});

  AuthSession? restored;
  AuthSession? _current;
  AuthException? failWith;
  int signOuts = 0;
  final users = const [
    DevUser(username: 'meiling', displayName: 'Mei Ling'),
    DevUser(username: 'arif', displayName: 'Arif'),
  ];

  @override
  Set<SignInOption> options = {
    SignInOption.google,
    SignInOption.emailCode,
    SignInOption.devUser,
  };

  @override
  AuthSession? get current => _current;

  @override
  Future<AuthSession?> restore() async => _current = restored;

  AuthSession _ok(AuthSession s) {
    final f = failWith;
    if (f != null) throw f;
    return _current = s;
  }

  @override
  Future<void> sendEmailCode(String email) async {
    final f = failWith;
    if (f != null) throw f;
  }

  @override
  Future<AuthSession> verifyEmailCode(String code) async => _ok(
    AuthSession(
      method: AuthMethod.clerk,
      subject: 'clerk_1',
      email: 'mei@example.com',
    ),
  );

  @override
  Future<OAuthRequest> beginGoogleSignIn() async => OAuthRequest(
    authorizeUrl: Uri.parse('https://accounts.example/o'),
    redirectPrefix: 'com.clerk.flutter://callback',
  );

  @override
  Future<AuthSession> completeGoogleSignIn(Uri redirect) async => _ok(
    const AuthSession(
      method: AuthMethod.clerk,
      subject: 'clerk_1',
      firstName: 'Mei',
    ),
  );

  /// When set, [devUsers] fails with it (e.g. a 404 from a Clerk-mode server).
  Object? devUsersError;

  @override
  Future<List<DevUser>> devUsers() async {
    final e = devUsersError;
    if (e != null) throw e;
    return users;
  }

  @override
  Future<AuthSession> signInAsDevUser(String username) async =>
      _ok(AuthSession(method: AuthMethod.dev, subject: username));

  @override
  Future<String?> sessionToken({bool forceRefresh = false}) async =>
      _current?.method == AuthMethod.clerk ? 'token' : null;

  @override
  String? get devUser =>
      _current?.method == AuthMethod.dev ? _current!.subject : null;

  @override
  Future<void> signOut() async {
    signOuts++;
    _current = null;
  }
}

/// The server's /v1/me for one user.
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository(this.current);

  Me current;
  final taken = <String>{'arif'};
  final updates = <Map<String, String?>>[];
  int deletes = 0;
  int meCalls = 0;
  Failure? meFails;

  @override
  Future<Me> me() async {
    meCalls++;
    final f = meFails;
    if (f != null) throw f;
    return current;
  }

  @override
  Future<Me> update({
    String? username,
    String? displayName,
    String? consentVersion,
  }) async {
    updates.add({
      'username': username,
      'displayName': displayName,
      'consentVersion': consentVersion,
    });
    if (username != null && taken.contains(username)) {
      throw const ApiFailure('USERNAME_TAKEN', statusCode: 409);
    }
    current = current.copyWith(
      username: username,
      displayName: displayName,
      consentVersion: consentVersion,
      needsConsent: consentVersion != null ? false : null,
      needsUsername: username != null ? false : null,
    );
    return current;
  }

  @override
  Future<UsernameAvailability> usernameAvailable(String username) async =>
      taken.contains(username)
      ? UsernameAvailability.taken
      : UsernameAvailability.available;

  @override
  Future<void> deleteAccount() async => deletes++;
}

class RecordingHooks implements SessionHooks {
  final events = <String>[];

  @override
  Future<void> onSignedIn() async => events.add('in');

  @override
  Future<void> onSignedOut({required bool removeDevice}) async =>
      events.add(removeDevice ? 'out+device' : 'out');
}
