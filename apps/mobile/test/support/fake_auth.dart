import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/auth/domain/entities/me.dart';
import 'package:bolui/features/auth/domain/repositories/account_repository.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/domain/repositories/session_repositories.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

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

/// A configured gateway; sign-ins succeed unless [failWith] is set.
class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({this.restored});

  AuthSession? restored;
  AuthSession? _current;
  AuthException? failWith;
  int signOuts = 0;

  @override
  bool configured = true;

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
  Future<String?> sessionToken({bool forceRefresh = false}) async =>
      _current == null ? null : 'token';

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

  /// Profile photo calls, in order: `ticket`, `set:<key>`, `remove`.
  final avatarCalls = <String>[];
  Failure? avatarFails;

  @override
  Future<PhotoUploadTicket> requestAvatarUpload({
    required String contentType,
    required int sizeBytes,
  }) async {
    avatarCalls.add('ticket');
    final f = avatarFails;
    if (f != null) throw f;
    return PhotoUploadTicket(
      key: 'avatars/${current.id}/a${avatarCalls.length}.jpg',
      url: 'https://storage.test/upload/avatar.jpg',
      headers: {'Content-Type': contentType},
      expiresAt: DateTime.utc(2026, 11, 30, 5),
    );
  }

  @override
  Future<Me> setAvatar(String photoKey) async {
    avatarCalls.add('set:$photoKey');
    return current = withAvatar(current, 'https://storage.test/$photoKey');
  }

  @override
  Future<Me> removeAvatar() async {
    avatarCalls.add('remove');
    return current = withAvatar(current, null);
  }

  @override
  Future<void> deleteAccount() async => deletes++;

  int resets = 0;
  Failure? resetFails;

  @override
  Future<Me> resetMyData() async {
    resets++;
    final f = resetFails;
    if (f != null) throw f;
    return current = withAvatar(current, null);
  }
}

/// [me] with another profile photo link.
Me withAvatar(Me me, String? url) => Me(
  id: me.id,
  username: me.username,
  displayName: me.displayName,
  email: me.email,
  usernameChangeAllowedAt: me.usernameChangeAllowedAt,
  consentVersion: me.consentVersion,
  currentConsentVersion: me.currentConsentVersion,
  needsUsername: me.needsUsername,
  needsConsent: me.needsConsent,
  friendCode: me.friendCode,
  deleting: me.deleting,
  avatarUrl: url,
);

class RecordingHooks implements SessionHooks {
  final events = <String>[];

  @override
  Future<void> onSignedIn() async => events.add('in');

  @override
  Future<void> onSignedOut() async => events.add('out');
}
