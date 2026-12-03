import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/router/routes.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/feed/presentation/screens/my_posts_screen.dart';
import 'package:bolui/features/feed/presentation/screens/post_detail_screen.dart';
import 'package:bolui/features/feed/presentation/widgets/my_post_row.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';
import '../../support/social_harness.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  Post mine(
    String id, {
    PostAudience audience = const PostAudience(friends: true),
    String? caption = 'Flat white',
    Map<ReactionKind, int> counts = const {},
    String shop = 'ZUS COFFEE',
  }) => post(
    id,
    isMine: true,
    author: user('me', name: 'Mei'),
    paymentId: 'pay-$id',
    audience: audience,
    caption: caption,
    counts: counts,
    counterpartyName: shop,
  );

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  appTest('BR-ACC-01 signed out: My posts asks to sign in', (
    tester,
    app,
  ) async {
    s.online = false;
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('social-sign-in')), findsOneWidget);
    expect(s.posts.calls, isEmpty);
  });

  appTest('each row: payment, first caption line, audience, reactions', (
    tester,
    app,
  ) async {
    s.groups.groups['g1'] = groupDetail('g1', name: 'Housemates PJ');
    s.posts.myPages[null] = FeedPage([
      mine(
        'p1',
        caption: '\n  Kopi with Aiman\nsecond line',
        audience: const PostAudience(friends: true, groupIds: ['g1', 'gone']),
        counts: {ReactionKind.like: 2, ReactionKind.wow: 1},
      ),
      mine(
        'p2',
        caption: null,
        audience: const PostAudience(friends: false, groupIds: ['g1']),
      ),
    ], null);
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();

    expect(find.text('My posts'), findsOneWidget);
    expect(find.byType(MyPostRow), findsNWidgets(2));
    expect(text(tester, 'my-post-amount-p1'), 'RM 12.50');
    expect(text(tester, 'my-post-caption-p1'), 'Kopi with Aiman');
    expect(find.byKey(const Key('my-post-caption-p2')), findsNothing);
    expect(
      text(tester, 'my-post-audience-p1'),
      'Friends, Housemates PJ, 1 group you left',
    );
    expect(text(tester, 'my-post-audience-p2'), 'Housemates PJ');
    final reactions = find.byKey(const Key('my-post-reactions-p1'));
    expect(
      find.descendant(of: reactions, matching: find.text('👍')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: reactions, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: reactions, matching: find.text('😮')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('my-post-reactions-p2')), findsNothing);
    // No "·" separators in the meta lines.
    expect(find.textContaining('·'), findsNothing);
  });

  appTest('an empty list says how to share a payment', (tester, app) async {
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-posts-empty')), findsOneWidget);
    expect(find.text('Nothing shared yet'), findsOneWidget);
  });

  appTest('offline: the feed’s offline picture and Try again', (
    tester,
    app,
  ) async {
    s.posts.fail['myPosts'] = const NetworkFailure('offline');
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-posts-error')), findsOneWidget);
    expect(
      find.text('No connection. Try again when you are online.'),
      findsOne,
    );
    s.posts.fail.clear();
    s.posts.myPages[null] = FeedPage([mine('p1')], null);
    await tester.tap(find.byKey(const Key('social-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-post-p1')), findsOneWidget);
  });

  appTest('pages with the cursor like the feed', (tester, app) async {
    s.posts.myPages[null] = FeedPage([
      for (var i = 1; i <= 3; i++) mine('p$i'),
    ], 'c1');
    s.posts.myPages['c1'] = FeedPage([mine('p4', shop: 'Tealive')], null);
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('my-post-p4')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tealive'), findsOneWidget);
    expect(s.posts.calls.where((c) => c == 'myPosts'), hasLength(2));
  });

  appTest('options → Delete post → confirm sheet → gone from the list', (
    tester,
    app,
  ) async {
    s.posts.myPages[null] = FeedPage([mine('p1'), mine('p2')], null);
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('my-post-more-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my-post-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this post?'), findsOneWidget);
    // Cancel keeps it.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(s.posts.deleted, isEmpty);

    await tester.tap(find.byKey(const Key('my-post-more-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my-post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my-post-delete-confirm')));
    await tester.pumpAndSettle();
    expect(s.posts.deleted, ['p1']);
    expect(find.byKey(const Key('my-post-p1')), findsNothing);
    expect(find.byKey(const Key('my-post-p2')), findsOneWidget);
    expect(find.text('Post deleted'), findsOneWidget);
  });

  appTest('swipe left to delete, behind the same confirm', (tester, app) async {
    s.posts.myPages[null] = FeedPage([mine('p1'), mine('p2')], null);
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('my-post-p2')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete this post?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-post-delete-confirm')));
    await tester.pumpAndSettle();
    expect(s.posts.deleted, ['p2']);
    expect(find.byKey(const Key('my-post-p2')), findsNothing);
  });

  appTest('a failed delete keeps the row and says why', (tester, app) async {
    s.posts.myPages[null] = FeedPage([mine('p1')], null);
    s.posts.fail['delete'] = const NetworkFailure('offline');
    await app.pump(tester, const MyPostsScreen(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('my-post-p1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my-post-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('my-post-p1')), findsOneWidget);
    expect(
      find.text('No connection. Try again when you are online.'),
      findsOne,
    );
  });

  appTest('Me → My posts → a post → delete there: the list updates', (
    tester,
    app,
  ) async {
    await existingUser(app);
    s.posts.myPages[null] = FeedPage([mine('p1'), mine('p2')], null);
    s.posts.posts['p1'] = mine('p1');
    await pumpAppRouter(tester, app, location: Routes.me, extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('me-my-posts')));
    await tester.tap(find.byKey(const Key('me-my-posts')));
    await tester.pumpAndSettle();
    expect(find.byType(MyPostsScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('my-post-p1')));
    await tester.pumpAndSettle();
    expect(find.byType(PostDetailScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('social-confirm-ok')));
    await tester.pumpAndSettle();

    expect(find.byType(MyPostsScreen), findsOneWidget);
    expect(s.posts.deleted, ['p1']);
    expect(find.byKey(const Key('my-post-p1')), findsNothing);
    expect(find.byKey(const Key('my-post-p2')), findsOneWidget);
  });
}
