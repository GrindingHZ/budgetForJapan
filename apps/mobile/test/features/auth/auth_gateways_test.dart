import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/dev/dev_auth_gateway.dart';
import 'package:bolui/features/auth/data/gateways/clerk_auth_gateway.dart';
import 'package:bolui/features/auth/data/gateways/clerk_client.dart';
import 'package:bolui/features/auth/data/gateways/session_auth_gateway.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/domain/rules/account_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../support/fake_auth.dart';

/// A Clerk SDK stand-in (no Clerk keys exist yet, BRIEF).
class FakeClerk implements ClerkClient {
  String? user;
  String? sentTo;
  final tokens = <bool>[];
  bool signedOut = false;

  @override
  Future<void> initialize() async {}

  @override
  String? get userId => user;

  @override
  String? get email => user == null ? null : 'mei@example.com';

  @override
  String? get firstName => 'Mei';

  @override
  Future<String> sessionToken({bool forceRefresh = false}) async {
    tokens.add(forceRefresh);
    return forceRefresh ? 'jwt-2' : 'jwt-1';
  }

  @override
  Future<void> startEmailCode(String email) async => sentTo = email;

  @override
  Future<void> attemptEmailCode(String code) async {
    if (code != '424242') {
      throw const ClerkCallError(['form_code_incorrect']);
    }
    user = 'user_clerk_1';
  }

  @override
  Future<Uri> startGoogle() async => Uri.parse('https://accounts.example/o');

  @override
  String get oauthRedirectPrefix => 'com.clerk.flutter://callback';

  @override
  String get oauthUserAgent => 'ua';

  @override
  Future<void> completeGoogle(Uri redirect) async => user = 'user_google';

  @override
  Future<void> signOut() async {
    signedOut = true;
    user = null;
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('AccountRules', () {
    test('BR-ACC-03 username: 3–20 of a–z 0–9 _ ., starts with a letter', () {
      expect(AccountRules.isValidUsername('meiling'), isTrue);
      expect(AccountRules.isValidUsername('Mei.Ling_2'), isTrue);
      expect(AccountRules.isValidUsername('ab'), isFalse);
      expect(AccountRules.isValidUsername('9lives'), isFalse);
      expect(AccountRules.isValidUsername('a' * 21), isFalse);
      expect(AccountRules.isValidUsername('mei ling'), isFalse);
      expect(AccountRules.suggestUsername('Mei Ling'), 'meiling');
      expect(AccountRules.suggestUsername('12'), '');
    });

    test('BR-ACC-04 display name 1–40; default first name or email part', () {
      expect(AccountRules.isValidDisplayName(' '), isFalse);
      expect(AccountRules.isValidDisplayName('x' * 41), isFalse);
      expect(
        AccountRules.defaultDisplayName(firstName: 'Mei', email: 'a@b.c'),
        'Mei',
      );
      expect(
        AccountRules.defaultDisplayName(email: 'mei.ling@b.c'),
        'mei.ling',
      );
    });

    test('BR-ACC-05 username change once every 30 days', () {
      final now = DateTime.utc(2026, 11, 30);
      expect(AccountRules.canChangeUsername(testMe(), now), isTrue);
      expect(
        AccountRules.canChangeUsername(
          testMe(usernameChangeAllowedAt: now.add(const Duration(days: 1))),
          now,
        ),
        isFalse,
      );
    });

    test('BR-ACC-07/08 different-account prompt and delete confirmation', () {
      expect(
        AccountRules.asksDifferentAccount(
          lastAccountId: 'a',
          newAccountId: 'b',
          phoneHasData: true,
        ),
        isTrue,
      );
      expect(
        AccountRules.asksDifferentAccount(
          lastAccountId: null,
          newAccountId: 'b',
          phoneHasData: true,
        ),
        isFalse,
      );
      expect(
        AccountRules.asksDifferentAccount(
          lastAccountId: 'b',
          newAccountId: 'b',
          phoneHasData: true,
        ),
        isFalse,
      );
      expect(
        AccountRules.deleteConfirmed(testMe(username: 'meiling'), 'MEILING '),
        isTrue,
      );
      expect(AccountRules.deleteConfirmed(testMe(), ''), isFalse);
    });
  });

  group('ClerkAuthGateway', () {
    test('no publishable key: no options and notConfigured', () async {
      final g = ClerkAuthGateway(publishableKey: '', client: FakeClerk());
      expect(g.options, isEmpty);
      expect(await g.restore(), isNull);
      await expectLater(
        g.sendEmailCode('a@b.c'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.error,
            'error',
            AuthError.notConfigured,
          ),
        ),
      );
      expect(await g.sessionToken(), isNull);
    });

    test('TR-AUT-01 email code sign-in, fresh tokens, sign out', () async {
      final clerk = FakeClerk();
      final g = ClerkAuthGateway(publishableKey: 'pk_test_x', client: clerk);
      expect(g.options, {SignInOption.google, SignInOption.emailCode});
      await g.sendEmailCode(' mei@example.com ');
      expect(clerk.sentTo, 'mei@example.com');
      await expectLater(
        g.verifyEmailCode('000000'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.error,
            'error',
            AuthError.codeInvalid,
          ),
        ),
      );
      final s = await g.verifyEmailCode('424242');
      expect(s.method, AuthMethod.clerk);
      expect(s.subject, 'user_clerk_1');
      expect(await g.sessionToken(), 'jwt-1');
      expect(await g.sessionToken(forceRefresh: true), 'jwt-2');
      expect(g.devUser, isNull);
      await g.signOut();
      expect(clerk.signedOut, isTrue);
      expect(await g.sessionToken(), isNull);
    });

    test('Google: an OAuth request, then the redirect completes it', () async {
      final g = ClerkAuthGateway(publishableKey: 'pk', client: FakeClerk());
      final req = await g.beginGoogleSignIn();
      expect(req.redirectPrefix, 'com.clerk.flutter://callback');
      final s = await g.completeGoogleSignIn(
        Uri.parse('com.clerk.flutter://callback?rotating_token_nonce=x'),
      );
      expect(s.subject, 'user_google');
      expect(s.firstName, 'Mei');
    });
  });

  test('TR-AUT-02 the dev gateway keeps the username and sends it', () async {
    final prefs = SharedPreferencesAsync();
    final g = DevAuthGateway(
      prefs: prefs,
      listUsers: () async => const [
        DevUser(username: 'meiling', displayName: 'Mei Ling'),
      ],
    );
    expect((await g.devUsers()).single.username, 'meiling');
    await g.signInAsDevUser('meiling');
    expect(g.devUser, 'meiling');
    expect(await g.sessionToken(), isNull);
    final again = DevAuthGateway(prefs: prefs, listUsers: () async => []);
    expect((await again.restore())!.subject, 'meiling');
    await again.signOut();
    expect(
      await DevAuthGateway(prefs: prefs, listUsers: () async => []).restore(),
      isNull,
    );
  });

  test(
    'SessionAuthGateway restores the gateway that signed in; no dev in prod',
    () async {
      final prefs = SharedPreferencesAsync();
      final store = PrefsSessionStore(prefs);
      final dev = DevAuthGateway(prefs: prefs, listUsers: () async => []);
      final clerk = ClerkAuthGateway(publishableKey: '', client: FakeClerk());
      final g = SessionAuthGateway(clerk: clerk, dev: dev, store: store);
      expect(g.options, {SignInOption.devUser});
      await g.signInAsDevUser('arif');
      expect(g.devUser, 'arif');
      final restarted = SessionAuthGateway(
        clerk: clerk,
        dev: dev,
        store: store,
      );
      expect((await restarted.restore())!.method, AuthMethod.dev);
      expect(restarted.devUser, 'arif');

      final prod = SessionAuthGateway(clerk: clerk, dev: null, store: store);
      expect(prod.options, isEmpty);
      await expectLater(
        prod.signInAsDevUser('arif'),
        throwsA(isA<AuthException>()),
      );
      expect(await prod.restore(), isNull);
    },
  );
}
