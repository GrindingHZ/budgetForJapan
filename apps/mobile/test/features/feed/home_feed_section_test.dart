import 'package:bolui/features/feed/presentation/widgets/home_feed_section.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Widget home() =>
      const Scaffold(body: SingleChildScrollView(child: HomeFeedSection()));

  appTest('Home shows the newest three posts with See all', (
    tester,
    app,
  ) async {
    s.posts.feedPages[null] = FeedPage([
      for (var i = 1; i <= 5; i++) post('p$i'),
    ], null);
    await app.pump(tester, home(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.text('From friends'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.byKey(const Key('home-post-p1')), findsOneWidget);
    expect(find.byKey(const Key('home-post-p3')), findsOneWidget);
    expect(find.byKey(const Key('home-post-p4')), findsNothing);
  });

  appTest('my own posts are left out', (tester, app) async {
    s.posts.feedPages[null] = FeedPage([
      post('mine', isMine: true),
      post('theirs'),
    ], null);
    await app.pump(tester, home(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-post-mine')), findsNothing);
    expect(find.byKey(const Key('home-post-theirs')), findsOneWidget);
  });

  appTest('nothing on Home when the feed is empty', (tester, app) async {
    await app.pump(tester, home(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-feed')), findsNothing);
  });

  appTest('nothing on Home when signed out', (tester, app) async {
    s.online = false;
    await app.pump(tester, home(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-feed')), findsNothing);
  });

  appTest('a post shows its reactions as emoji', (tester, app) async {
    s.posts.feedPages[null] = FeedPage([
      post('p1', counts: {ReactionKind.like: 2, ReactionKind.wow: 1}),
    ], null);
    await app.pump(tester, home(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.text('👍 2  😮 1'), findsOneWidget);
  });
}
