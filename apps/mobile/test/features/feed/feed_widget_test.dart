import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/feed/presentation/screens/feed_tab.dart';
import 'package:bolui/features/feed/presentation/screens/post_detail_screen.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';
import '../../support/social_harness.dart';

ReactionState rs(Map<ReactionKind, int> c, [ReactionKind? mine]) =>
    ReactionState(counts: ReactionCounts(c), mine: mine);

String chipText(WidgetTester tester, String key) {
  final chip = tester.widget<ChoiceChip>(find.byKey(Key(key)));
  return (chip.label as Text).data!;
}

bool chipSelected(WidgetTester tester, String key) =>
    tester.widget<ChoiceChip>(find.byKey(Key(key))).selected;

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Widget feed() => const Scaffold(body: FeedTab());

  appTest('BR-ACC-01 signed out: the feed asks to sign in', (
    tester,
    app,
  ) async {
    s.online = false;
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('social-sign-in')), findsOneWidget);
    expect(s.posts.calls, isEmpty);
  });

  appTest('an empty feed says how to get posts', (tester, app) async {
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feed-empty')), findsOneWidget);
  });

  appTest('TC-PST-01 a post card: amount, shop, category, date, caption; '
      'no raw text', (tester, app) async {
    s.posts.feedPages[null] = FeedPage([
      post('p1', counts: {ReactionKind.wow: 2}, mine: ReactionKind.wow),
    ], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.text('RM 12.50'), findsOneWidget);
    expect(find.text('ZUS COFFEE'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('29 Nov 2026'), findsOneWidget);
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('Flat white'), findsOneWidget);
    expect(find.text('Mei Ling'), findsOneWidget);
    expect(find.textContaining('You have SPENT'), findsNothing);
    expect(chipText(tester, 'reaction-p1-wow'), 'Wow 2');
    expect(chipSelected(tester, 'reaction-p1-wow'), isTrue);
    expect(chipText(tester, 'reaction-p1-like'), 'Like');
  });

  appTest('BR-REA-01 tap sets, tap again removes; counts change at once', (
    tester,
    app,
  ) async {
    s.posts.feedPages[null] = FeedPage([
      post('p1', counts: {ReactionKind.like: 1}),
    ], null);
    s.posts.reactAnswer = (id, kind) => kind == null
        ? rs({ReactionKind.like: 1})
        : rs({ReactionKind.like: 1, kind: 1}, kind);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reaction-p1-same')));
    await tester.pumpAndSettle();
    expect(chipText(tester, 'reaction-p1-same'), 'Same 1');
    expect(chipSelected(tester, 'reaction-p1-same'), isTrue);
    await tester.tap(find.byKey(const Key('reaction-p1-same')));
    await tester.pumpAndSettle();
    expect(chipText(tester, 'reaction-p1-same'), 'Same');
    expect(chipSelected(tester, 'reaction-p1-same'), isFalse);
    expect(s.posts.calls.where((c) => c != 'feed'), [
      'react',
      'removeReaction',
    ]);
  });

  appTest('a failed reaction rolls back and says why', (tester, app) async {
    s.posts.feedPages[null] = FeedPage([post('p1')], null);
    s.posts.fail['react'] = const NetworkFailure('offline');
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reaction-p1-smart')));
    await tester.pumpAndSettle();
    expect(chipText(tester, 'reaction-p1-smart'), 'Smart');
    expect(chipSelected(tester, 'reaction-p1-smart'), isFalse);
    expect(
      find.text('No connection. Try again when you are online.'),
      findsOneWidget,
    );
  });

  appTest('TR-FED-01 cursor paging loads the next page once', (
    tester,
    app,
  ) async {
    s.posts.feedPages[null] = FeedPage([
      for (var i = 0; i < 3; i++) post('a$i', caption: null),
    ], 'c2');
    s.posts.feedPages['c2'] = FeedPage([post('b1', caption: null)], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('post-b1')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('post-b1')), findsOneWidget);
    expect(s.posts.calls.where((c) => c == 'feed'), hasLength(2));
  });

  appTest('a photo that does not load shows its error state', (
    tester,
    app,
  ) async {
    s.posts.feedPages[null] = FeedPage([
      post('p1', photoUrl: 'https://storage.test/post-photos/expired.jpg'),
    ], null);
    await app.pump(tester, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('post-photo-p1')), findsOneWidget);
    expect(find.text('Photo not loaded. Tap to try again.'), findsOneWidget);
  });

  appTest('a card opens /posts/:id', (tester, app) async {
    s.posts.feedPages[null] = FeedPage([post('p1')], null);
    await pumpRouted(tester, app, feed(), extra: s.overrides);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZUS COFFEE'));
    await tester.pumpAndSettle();
    expect(find.text('route /posts/p1'), findsOneWidget);
  });

  group('Post detail', () {
    appTest('BR-REA-02 the author sees who reacted and can delete', (
      tester,
      app,
    ) async {
      s.posts.posts['p1'] = post(
        'p1',
        isMine: true,
        paymentId: 'pay-1',
        counts: {ReactionKind.ouch: 1},
      );
      s.posts.reactorsOf['p1'] = [
        Reactor(
          user: user('meiling', name: 'Mei Ling'),
          kind: ReactionKind.ouch,
          reactedAt: DateTime.utc(2026, 11, 29),
        ),
      ];
      await s.links.add('pay-1', 'p1');
      await app.pump(
        tester,
        const PostDetailScreen(postId: 'p1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.text('Who reacted'), findsOneWidget);
      expect(find.byKey(const Key('reactor-meiling')), findsOneWidget);
      await tester.tap(find.byKey(const Key('post-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this post?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('social-confirm-ok')));
      await tester.pumpAndSettle();
      expect(s.posts.deleted, ['p1']);
      expect(await s.links.postIdsOf('pay-1'), isEmpty);
    });

    appTest('another viewer sees no delete and no reactors', (
      tester,
      app,
    ) async {
      s.posts.posts['p1'] = post('p1');
      await app.pump(
        tester,
        const PostDetailScreen(postId: 'p1'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('post-delete')), findsNothing);
      expect(find.byKey(const Key('post-reactors')), findsNothing);
      expect(s.posts.calls, ['post']);
    });

    appTest('TR-FED-03 a post I may not see is NOT_FOUND', (tester, app) async {
      await app.pump(
        tester,
        const PostDetailScreen(postId: 'gone'),
        extra: s.overrides,
      );
      await tester.pumpAndSettle();
      expect(
        find.text("This post was deleted, or you can't see it."),
        findsOneWidget,
      );
    });
  });
}
