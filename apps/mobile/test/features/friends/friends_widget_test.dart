import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/friends/domain/entities/friends.dart';
import 'package:bolui/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:bolui/features/friends/presentation/screens/blocks_screen.dart';
import 'package:bolui/features/friends/presentation/screens/friends_tab.dart';
import 'package:bolui/features/friends/presentation/screens/my_qr_screen.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Widget scaffold(Widget child) => Scaffold(body: child);

  appTest('BR-ACC-01 signed out: a sign-in prompt instead of friends', (
    tester,
    app,
  ) async {
    s.online = false;
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('social-sign-in')), findsOneWidget);
    expect(s.friends.calls, isEmpty);
  });

  appTest('Friends lists friends (name + username) and pending requests', (
    tester,
    app,
  ) async {
    s.friends.friendsList.add(
      Friend(
        user: user('arif', name: 'Arif'),
        since: DateTime.utc(2026),
      ),
    );
    s.friends.incoming.add(request('r1', user('meiling', name: 'Mei Ling')));
    s.friends.outgoing.add(
      request('r2', user('farah', name: 'Farah'), d: RequestDirection.outgoing),
    );
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.text('Arif'), findsOneWidget);
    expect(find.text('@arif'), findsOneWidget);
    expect(find.text('Requests (1)'), findsOneWidget);
    expect(find.text('@meiling wants to be friends'), findsOneWidget);
    expect(find.text('Sent (1)'), findsOneWidget);
    expect(find.text('1 friend'), findsOneWidget);
  });

  appTest('TC-FRD-01 Accept makes a friend; Decline and Cancel', (
    tester,
    app,
  ) async {
    s.friends.incoming
      ..add(request('r1', user('meiling', name: 'Mei Ling')))
      ..add(request('r3', user('kev', name: 'Kev')));
    s.friends.outgoing.add(
      request('r2', user('farah', name: 'Farah'), d: RequestDirection.outgoing),
    );
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-accept-r1')));
    await tester.pumpAndSettle();
    expect(find.text('You and Mei Ling are now friends'), findsOneWidget);
    expect(find.byKey(const Key('friend-meiling')), findsOneWidget);
    await tester.tap(find.byKey(const Key('friend-decline-r3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-in-r3')), findsNothing);
    await tester.tap(find.byKey(const Key('friend-cancel-r2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('request-out-r2')), findsNothing);
    expect(s.friends.calls, containsAll(['accept', 'decline', 'cancel']));
  });

  appTest('a double tap on Accept sends one request and keeps the success '
      'message', (tester, app) async {
    s.friends.incoming.add(request('r1', user('meiling', name: 'Mei Ling')));
    final answer = s.friends.gates['accept'] = Completer<void>();
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-accept-r1')));
    await tester.tap(find.byKey(const Key('friend-decline-r1')));
    await tester.tap(find.byKey(const Key('friend-accept-r1')));
    answer.complete();
    await tester.pumpAndSettle();
    expect(s.friends.calls.where((c) => c == 'accept'), hasLength(1));
    expect(s.friends.calls, isNot(contains('decline')));
    expect(find.text('You and Mei Ling are now friends'), findsOneWidget);
  });

  appTest('REQUEST_EXPIRED on accept shows its message', (tester, app) async {
    s.friends.incoming.add(request('r1', user('meiling')));
    s.friends.fail['accept'] = const ApiFailure(
      'REQUEST_EXPIRED',
      statusCode: 410,
    );
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-accept-r1')));
    await tester.pumpAndSettle();
    expect(find.text('This request has expired.'), findsOneWidget);
  });

  appTest('BR-FRD-03/04 remove and block a friend after a confirm', (
    tester,
    app,
  ) async {
    s.friends.friendsList
      ..add(
        Friend(
          user: user('arif', name: 'Arif'),
          since: DateTime.utc(2026),
        ),
      )
      ..add(
        Friend(
          user: user('kev', name: 'Kev'),
          since: DateTime.utc(2026),
        ),
      );
    await app.pump(tester, scaffold(const FriendsTab()), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-menu-arif')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-remove')));
    await tester.pumpAndSettle();
    expect(find.text('Remove Arif from your friends?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('social-confirm-ok')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-arif')), findsNothing);
    await tester.tap(find.byKey(const Key('friend-menu-kev')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-block')));
    await tester.pumpAndSettle();
    expect(find.text('Block Kev?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('social-confirm-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Kev is blocked'), findsOneWidget);
    expect(s.friends.blocked.single.user.id, 'kev');
  });

  appTest('blocks list with Unblock', (tester, app) async {
    s.friends.blocked.add(
      BlockedUser(
        user: user('kev', name: 'Kev'),
        blockedAt: DateTime.utc(2026),
      ),
    );
    await app.pump(tester, const BlocksScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unblock-kev')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocks-empty')), findsOneWidget);
  });

  group('Add friend', () {
    appTest('TC-FRD-02 a scanned code opens a confirm screen; Send sends it', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const AddFriendScreen(code: 'bolui://friend/K7Q2MZ9D'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.text('K7Q2MZ9D'), findsOneWidget);
      expect(s.friends.calls, isEmpty);
      await tester.tap(find.byKey(const Key('add-friend-send-code')));
      await tester.pumpAndSettle();
      expect(s.friends.sentCode, 'K7Q2MZ9D');
      expect(find.text('Friend request sent to Arif'), findsOneWidget);
    });

    appTest('TC-FRD-03 both asked: friends at once', (tester, app) async {
      s.friends.sendStatus = FriendRequestStatus.accepted;
      await app.pump(
        tester,
        const AddFriendScreen(code: 'K7Q2MZ9D'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-friend-send-code')));
      await tester.pumpAndSettle();
      expect(find.text('You and Arif are now friends'), findsOneWidget);
    });

    for (final (code, status, details, text) in [
      (
        'REQUEST_EXISTS',
        409,
        <String, Object?>{},
        'A request is already waiting.',
      ),
      (
        'REQUEST_EXISTS',
        409,
        <String, Object?>{'retryAfter': '2026-12-04T00:00:00.000Z'},
        'You can ask again from 4 Dec.',
      ),
      ('ALREADY_FRIENDS', 409, <String, Object?>{}, 'You are already friends.'),
      (
        'FRIEND_LIMIT_REACHED',
        409,
        <String, Object?>{'who': 'them'},
        'They have 500 friends, the most allowed.',
      ),
      (
        'BLOCKED',
        403,
        <String, Object?>{},
        'You blocked this person. Unblock them first.',
      ),
      (
        'NOT_FOUND',
        404,
        <String, Object?>{},
        'No one found with that username or code.',
      ),
    ]) {
      appTest('TC-FRD-04/06/07 $code ${details.keys.join()} shows its copy', (
        tester,
        app,
      ) async {
        s.friends.fail['sendToCode'] = ApiFailure(
          code,
          statusCode: status,
          details: details,
        );
        await app.pump(
          tester,
          const AddFriendScreen(code: 'K7Q2MZ9D'),
          extra: s.overrides,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('add-friend-send-code')));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
      });
    }

    appTest('a link that is not a friend code is refused', (tester, app) async {
      await app.pump(
        tester,
        const AddFriendScreen(code: 'bolui://post/1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('add-friend-invalid')), findsOneWidget);
    });

    appTest('BR-FRD-01 exact username search, then Add', (tester, app) async {
      s.friends.users['arif'] = user('arif', name: 'Arif');
      await app.pump(tester, const AddFriendScreen(), extra: s.overrides);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('add-friend-username')),
        'nobody',
      );
      await tester.tap(find.byKey(const Key('add-friend-search')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('add-friend-none')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('add-friend-username')),
        'Arif',
      );
      await tester.tap(find.byKey(const Key('add-friend-search')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('add-friend-found')), findsOneWidget);
      await tester.tap(find.byKey(const Key('add-friend-send')));
      await tester.pumpAndSettle();
      expect(s.friends.sentUsername, 'arif');
      expect(find.text('Requested'), findsOneWidget);
    });

    appTest('a typed friend code is sent', (tester, app) async {
      await app.pump(tester, const AddFriendScreen(), extra: s.overrides);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('add-friend-code')),
        'K7Q2MZ9D',
      );
      await tester.tap(find.byKey(const Key('add-friend-send-typed-code')));
      await tester.pumpAndSettle();
      expect(s.friends.sentCode, 'K7Q2MZ9D');
      expect(find.text('Friend request sent to Arif'), findsOneWidget);
    });
  });

  appTest('My QR shows the bolui://friend link code', (tester, app) async {
    await app.pump(tester, const MyQrScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-qr')), findsOneWidget);
    expect(find.text('K7Q2MZ9D'), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-qr-share')));
    expect(s.shared, ['bolui://friend/K7Q2MZ9D']);
  });
}
