import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saku/core/error/failure.dart';
import 'package:saku/core/router/deep_links.dart';
import 'package:saku/features/capture/data/services/payment_apps.dart';
import 'package:saku/features/feed/presentation/screens/post_detail_screen.dart';
import 'package:saku/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:saku/features/groups/presentation/screens/group_screen.dart';
import 'package:saku/features/onboarding/domain/onboarding_rules.dart';
import 'package:saku/features/posts/domain/entities/post.dart';
import 'package:saku/features/posts/presentation/screens/share_sheet_screen.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/seed.dart';
import '../../support/social_fixtures.dart';
import '../../support/social_harness.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  appTest(
    'TC-FRD-02 saku://friend/<code> → /friends/add?code= confirm screen',
    (tester, app) async {
      await existingUser(app);
      final location = deepLinkLocation(Uri.parse('saku://friend/K7Q2MZ9D'))!;
      await pumpAppRouter(tester, app, location: location, extra: s.overrides);
      await tester.pumpAndSettle();
      expect(find.byType(AddFriendScreen), findsOneWidget);
      expect(find.byKey(const Key('add-friend-code-value')), findsOneWidget);
      expect(find.text('K7Q2MZ9D'), findsOneWidget);
    },
  );

  appTest('saku://post/<id> → /posts/<id>', (tester, app) async {
    await existingUser(app);
    s.posts.posts['p1'] = post('p1');
    await pumpAppRouter(
      tester,
      app,
      location: deepLinkLocation(Uri.parse('saku://post/p1'))!,
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    expect(find.byType(PostDetailScreen), findsOneWidget);
    expect(find.text('ZUS COFFEE'), findsOneWidget);
  });

  appTest('saku://group/<id> → /groups/<id> with the leaderboard', (
    tester,
    app,
  ) async {
    await existingUser(app);
    s.groups.groups['g1'] = groupDetail('g1');
    s.leaderboard.fail['leaderboard'] = const NetworkFailure('offline');
    await pumpAppRouter(
      tester,
      app,
      location: deepLinkLocation(Uri.parse('saku://group/g1'))!,
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    expect(find.byType(GroupScreen), findsOneWidget);
    expect(find.byKey(const Key('leaderboard')), findsOneWidget);
  });

  appTest('/friends (push friend_request_received) opens Social → Friends', (
    tester,
    app,
  ) async {
    await existingUser(app);
    s.friends.incoming.add(request('r1', user('meiling', name: 'Mei Ling')));
    await pumpAppRouter(
      tester,
      app,
      location: '/friends?tab=requests',
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-accept-r1')), findsOneWidget);
  });

  appTest('the Social tab shows the feed when signed in', (tester, app) async {
    await existingUser(app);
    s.posts.feedPages[null] = FeedPage([post('p1')], null);
    await pumpAppRouter(tester, app, location: '/social', extra: s.overrides);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('post-p1')), findsOneWidget);
  });

  appTest('Payment → Share opens the Share sheet', (tester, app) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await pumpAppRouter(
      tester,
      app,
      location: '/payments/p1',
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('detail-share')));
    await tester.tap(find.byKey(const Key('detail-share')));
    await tester.pumpAndSettle();
    expect(find.byType(ShareSheetScreen), findsOneWidget);
    expect(find.byKey(const Key('share-preview')), findsOneWidget);
  });
}
