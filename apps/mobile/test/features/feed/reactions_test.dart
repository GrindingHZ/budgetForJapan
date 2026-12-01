import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/feed/domain/rules/reaction_toggle.dart';
import 'package:bolui/features/feed/presentation/providers/feed_providers.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/social_fixtures.dart';

ReactionState rs(Map<ReactionKind, int> c, [ReactionKind? mine]) =>
    ReactionState(counts: ReactionCounts(c), mine: mine);

void main() {
  group('BR-REA-01 ReactionToggle', () {
    test('a first tap sets the reaction (PUT)', () {
      final t = ReactionToggle.tap(rs({}), ReactionKind.wow);
      expect(t.remove, isFalse);
      expect(t.next, rs({ReactionKind.wow: 1}, ReactionKind.wow));
    });

    test('another kind replaces mine (PUT)', () {
      final t = ReactionToggle.tap(
        rs({ReactionKind.like: 3, ReactionKind.same: 1}, ReactionKind.like),
        ReactionKind.same,
      );
      expect(t.remove, isFalse);
      expect(
        t.next,
        rs({ReactionKind.like: 2, ReactionKind.same: 2}, ReactionKind.same),
      );
    });

    test('the same kind again removes it (DELETE)', () {
      final t = ReactionToggle.tap(
        rs({ReactionKind.ouch: 1}, ReactionKind.ouch),
        ReactionKind.ouch,
      );
      expect(t.remove, isTrue);
      expect(t.next, rs({ReactionKind.ouch: 0}));
      expect(t.next.mine, isNull);
    });
  });

  group('ReactionOverrides (optimistic update with rollback)', () {
    late SocialFakes fakes;
    setUp(() => fakes = SocialFakes());

    test(
      'TC-REA-01 the count changes at once, then takes the server state',
      () async {
        final app = TestApp();
        addTearDown(app.close);
        final c = app.container(extra: fakes.overrides);
        final p = post('p1', counts: {ReactionKind.like: 2});
        fakes.posts.reactAnswer = (id, kind) =>
            rs({ReactionKind.like: 5}, ReactionKind.like);
        final notifier = c.read(reactionOverridesProvider.notifier);
        final f = notifier.tap(p, ReactionKind.like);
        expect(
          c.read(reactionOverridesProvider)['p1'],
          rs({ReactionKind.like: 3}, ReactionKind.like),
        );
        await f;
        expect(
          c.read(reactionOverridesProvider)['p1'],
          rs({ReactionKind.like: 5}, ReactionKind.like),
        );
        expect(fakes.posts.calls, ['react']);
      },
    );

    test('tapping my reaction calls DELETE', () async {
      final app = TestApp();
      addTearDown(app.close);
      final c = app.container(extra: fakes.overrides);
      final p = post(
        'p1',
        counts: {ReactionKind.smart: 1},
        mine: ReactionKind.smart,
      );
      fakes.posts.reactAnswer = (id, kind) => rs({});
      await c
          .read(reactionOverridesProvider.notifier)
          .tap(p, ReactionKind.smart);
      expect(fakes.posts.calls, ['removeReaction']);
      expect(c.read(reactionOverridesProvider)['p1']!.mine, isNull);
    });

    test('an error rolls back to the state before the tap', () async {
      final app = TestApp();
      addTearDown(app.close);
      final c = app.container(extra: fakes.overrides);
      final before = rs({ReactionKind.wow: 1}, ReactionKind.wow);
      final p = post(
        'p1',
        counts: {ReactionKind.wow: 1},
        mine: ReactionKind.wow,
      );
      fakes.posts.fail['react'] = const NetworkFailure('offline');
      await expectLater(
        c.read(reactionOverridesProvider.notifier).tap(p, ReactionKind.same),
        throwsA(isA<NetworkFailure>()),
      );
      expect(c.read(reactionOverridesProvider)['p1'], before);
    });

    test('a tap while the same post is busy is ignored', () async {
      final app = TestApp();
      addTearDown(app.close);
      final c = app.container(extra: fakes.overrides);
      final p = post('p1');
      fakes.posts.reactAnswer = (id, kind) => rs({kind!: 1}, kind);
      final n = c.read(reactionOverridesProvider.notifier);
      final first = n.tap(p, ReactionKind.like);
      await n.tap(p, ReactionKind.wow);
      await first;
      expect(fakes.posts.calls, ['react']);
      expect(c.read(reactionOverridesProvider)['p1']!.mine, ReactionKind.like);
    });
  });
}
