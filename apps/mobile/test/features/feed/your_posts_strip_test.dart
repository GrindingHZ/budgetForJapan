import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/router/routes.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/feed/presentation/screens/feed_tab.dart';
import 'package:bolui/features/feed/presentation/screens/post_detail_screen.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';
import '../../support/social_harness.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Widget feed() => const Scaffold(body: FeedTab());

  /// My post made [ago] before the test clock (30 Nov 2026 12:00 MYT).
  Post live(
    String id,
    Duration ago, {
    Map<ReactionKind, int> counts = const {},
    String shop = 'ZUS COFFEE',
  }) => post(
    id,
    isMine: true,
    author: user('me', name: 'Mei'),
    paymentId: 'pay-$id',
    counts: counts,
    counterpartyName: shop,
    createdAt: testNow.subtract(ago),
  );

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  appTest('Your posts: my live posts lead the feed with the time left', (
    tester,
    app,
  ) async {
    s.posts.livePages[null] = FeedPage([
      live(
        'p1',
        const Duration(hours: 6, minutes: 20),
        counts: {ReactionKind.like: 2, ReactionKind.wow: 1},
      ),
      live('p2', const Duration(hours: 23, minutes: 30), shop: 'Tealive'),
      // Past its 24 hours by the phone's clock: left out.
      live('p3', const Duration(hours: 24, minutes: 1), shop: 'Grab'),
    ], null);
    s.posts.feedPages[null] = FeedPage([post('f1')], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('your-posts')), findsOneWidget);
    expect(find.text('Your posts'), findsOneWidget);
    expect(text(tester, 'your-post-left-p1'), '17h left');
    expect(text(tester, 'your-post-left-p2'), '30m left');
    expect(find.byKey(const Key('your-post-p3')), findsNothing);
    final reactions = find.byKey(const Key('your-post-reactions-p1'));
    expect(
      find.descendant(of: reactions, matching: find.text('2')),
      findsOneWidget,
    );
    expect(find.text('No reactions yet'), findsOneWidget);
    // The strip comes before the feed's posts.
    expect(
      tester.getTopLeft(find.byKey(const Key('your-posts'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('post-f1'))).dy),
    );
    // Only my live posts are asked for.
    expect(s.posts.calls, containsAll(['livePosts', 'feed']));
    expect(s.posts.calls, isNot(contains('archivedPosts')));
  });

  appTest('no live post, or an error loading them: no strip', (
    tester,
    app,
  ) async {
    s.posts.feedPages[null] = FeedPage([post('f1')], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('your-posts')), findsNothing);
    expect(find.byKey(const Key('post-f1')), findsOneWidget);
  });

  appTest('a load error hides the strip but keeps the feed', (
    tester,
    app,
  ) async {
    s.posts.fail['livePosts'] = const NetworkFailure('offline');
    s.posts.feedPages[null] = FeedPage([post('f1')], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('your-posts')), findsNothing);
    expect(find.byKey(const Key('post-f1')), findsOneWidget);
  });

  appTest('an empty feed says posts last 24 hours', (tester, app) async {
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.text('No posts in the last 24 hours'), findsOneWidget);
  });

  appTest('a card opens the post; deleting it there leaves the strip', (
    tester,
    app,
  ) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    s.posts.livePages[null] = FeedPage([
      live('p1', const Duration(hours: 1)),
      live('p2', const Duration(hours: 2), shop: 'Tealive'),
    ], null);
    s.posts.feedPages[null] = FeedPage([post('f1')], null);
    s.posts.posts['p1'] = live('p1', const Duration(hours: 1));
    await pumpAppRouter(
      tester,
      app,
      location: Routes.socialTab('feed'),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('your-post-p1')));
    await tester.pumpAndSettle();
    expect(find.byType(PostDetailScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('social-confirm-ok')));
    await tester.pumpAndSettle();

    expect(s.posts.deleted, ['p1']);
    expect(find.byKey(const Key('your-post-p1')), findsNothing);
    expect(find.byKey(const Key('your-post-p2')), findsOneWidget);
  });
}
