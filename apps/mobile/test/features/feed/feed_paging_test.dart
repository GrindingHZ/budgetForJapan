import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/feed/presentation/providers/feed_providers.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';

void main() {
  test('a next page that was loading during a refresh is dropped, so no '
      'post shows twice', () async {
    final app = TestApp();
    addTearDown(app.close);
    final s = SocialFakes();
    s.posts.feedPages[null] = FeedPage([post('p3'), post('p2')], 'c1');
    final c = app.container(extra: s.overrides);
    final sub = c.listen(feedControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(feedControllerProvider.future);

    final gate = s.posts.feedGates['c1'] = Completer<void>();
    s.posts.feedPages['c1'] = FeedPage([post('p1')], null);
    final ctrl = c.read(feedControllerProvider.notifier);
    final more = ctrl.loadMore();

    // p2 was deleted meanwhile, so the fresh first page now reaches p1.
    s.posts.feedPages[null] = FeedPage([
      post('p4'),
      post('p3'),
      post('p1'),
    ], 'c2');
    await ctrl.refresh();
    gate.complete();
    await more;

    final shown = c.read(feedControllerProvider).value!;
    expect(shown.posts.map((p) => p.id), ['p4', 'p3', 'p1']);
    expect(shown.nextCursor, 'c2');
    expect(shown.loadingMore, isFalse);
  });
}
