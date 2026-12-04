import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../posts/domain/entities/post.dart';
import '../../domain/rules/reaction_toggle.dart';
import 'my_posts_providers.dart';

/// The loaded feed (TR-FED-01): newest first, cursor paging.
class FeedState {
  const FeedState({
    this.posts = const [],
    this.nextCursor,
    this.loadingMore = false,
    this.moreError,
  });

  final List<Post> posts;
  final String? nextCursor;
  final bool loadingMore;
  final Object? moreError;

  bool get hasMore => nextCursor != null;

  FeedState copyWith({
    List<Post>? posts,
    Object? nextCursor = _keep,
    bool? loadingMore,
    Object? moreError = _keep,
  }) => FeedState(
    posts: posts ?? this.posts,
    nextCursor: identical(nextCursor, _keep)
        ? this.nextCursor
        : nextCursor as String?,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: identical(moreError, _keep) ? this.moreError : moreError,
  );

  static const _keep = Object();
}

class FeedController extends AsyncNotifier<FeedState> {
  static const pageSize = 20;

  /// Bumped when the list is replaced (build, refresh), so a page that was
  /// loading for the old list is dropped instead of appended to the new one.
  int _generation = 0;

  @override
  Future<FeedState> build() async {
    _generation++;
    ref.watch(accountDataGenerationProvider);
    if (!ref.watch(onlineFeaturesEnabledProvider)) return const FeedState();
    final page = await ref.read(postsRepositoryProvider).feed(limit: pageSize);
    _remember(page.items);
    return FeedState(posts: page.items, nextCursor: page.nextCursor);
  }

  /// BR-PST-05: my own posts tell their payment, so the "Also delete the
  /// post?" question works for posts made before this install too.
  void _remember(List<Post> posts) {
    final links = ref.read(postLinksRepositoryProvider);
    // One at a time: each add reads and rewrites the whole stored map, so
    // adds run side by side would keep only the last.
    Future<void> addAll() async {
      for (final p in posts) {
        final paymentId = p.paymentId;
        if (p.isMine && paymentId != null) await links.add(paymentId, p.id);
      }
    }

    addAll().ignore();
  }

  /// Pull to refresh. Fresh counts replace the optimistic reactions.
  Future<void> refresh() async {
    final generation = ++_generation;
    final FeedPage page;
    try {
      page = await ref.read(postsRepositoryProvider).feed(limit: pageSize);
    } catch (_) {
      // A next page that was loading was dropped above: unblock paging.
      final cur = ref.mounted && generation == _generation ? state.value : null;
      if (cur != null && cur.loadingMore) {
        state = AsyncData(cur.copyWith(loadingMore: false));
      }
      rethrow;
    }
    if (!ref.mounted || generation != _generation) return;
    _remember(page.items);
    ref.read(reactionOverridesProvider.notifier).clear();
    state = AsyncData(
      FeedState(posts: page.items, nextCursor: page.nextCursor),
    );
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    final generation = _generation;
    state = AsyncData(s.copyWith(loadingMore: true, moreError: null));
    try {
      final page = await ref
          .read(postsRepositoryProvider)
          .feed(cursor: s.nextCursor, limit: pageSize);
      if (!ref.mounted || generation != _generation) return;
      _remember(page.items);
      final cur = state.value ?? s;
      final seen = {for (final p in cur.posts) p.id};
      state = AsyncData(
        cur.copyWith(
          posts: [
            ...cur.posts,
            for (final p in page.items)
              if (seen.add(p.id)) p,
          ],
          nextCursor: page.nextCursor,
          loadingMore: false,
        ),
      );
    } catch (e) {
      if (!ref.mounted || generation != _generation) return;
      final cur = state.value ?? s;
      state = AsyncData(cur.copyWith(loadingMore: false, moreError: e));
    }
  }

  /// A deleted post leaves the feed at once (BR-PST-05).
  void remove(String postId) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copyWith(
        posts: [
          for (final p in s.posts)
            if (p.id != postId) p,
        ],
      ),
    );
  }
}

final feedControllerProvider = AsyncNotifierProvider<FeedController, FeedState>(
  FeedController.new,
);

/// Optimistic reaction states by post id, on top of the loaded posts.
class ReactionOverrides extends Notifier<Map<String, ReactionState>> {
  final _inFlight = <String>{};

  @override
  Map<String, ReactionState> build() {
    ref.watch(sessionUserIdProvider);
    ref.watch(accountDataGenerationProvider);
    return const {};
  }

  /// The state to show for [post].
  ReactionState of(Post post) => state[post.id] ?? post.reactions;

  bool isBusy(String postId) => _inFlight.contains(postId);

  void clear() => state = const {};

  /// BR-REA-01: tap sets (PUT) or, on my current reaction, removes (DELETE).
  /// The count changes at once; on an error it goes back and the error is
  /// rethrown. Taps while a request of the same post runs are ignored.
  Future<void> tap(Post post, ReactionKind kind) async {
    if (_inFlight.contains(post.id)) return;
    final before = of(post);
    final t = ReactionToggle.tap(before, kind);
    _inFlight.add(post.id);
    state = {...state, post.id: t.next};
    try {
      final repo = ref.read(postsRepositoryProvider);
      final server = t.remove
          ? await repo.removeReaction(post.id)
          : await repo.react(post.id, kind);
      if (ref.mounted) state = {...state, post.id: server};
    } catch (_) {
      if (ref.mounted) state = {...state, post.id: before};
      rethrow;
    } finally {
      _inFlight.remove(post.id);
    }
  }
}

final reactionOverridesProvider =
    NotifierProvider<ReactionOverrides, Map<String, ReactionState>>(
      ReactionOverrides.new,
    );

/// One post (TR-FED-03: 404 when not visible).
final postDetailProvider = FutureProvider.autoDispose.family<Post, String>(
  (ref, id) => ref.watch(postsRepositoryProvider).post(id),
);

/// Who reacted (author only).
final reactorsProvider = FutureProvider.autoDispose
    .family<List<Reactor>, String>(
      (ref, id) => ref.watch(postsRepositoryProvider).reactors(id),
    );

/// Deletes my post everywhere: the server, the feed, my live posts and
/// archive (when loaded) and the local links.
Future<void> deletePost(Ref ref, String postId) async {
  await ref.read(postsRepositoryProvider).delete(postId);
  await ref.read(postLinksRepositoryProvider).removePost(postId);
  ref.read(feedControllerProvider.notifier).remove(postId);
  if (ref.exists(archiveControllerProvider)) {
    ref.read(archiveControllerProvider.notifier).remove(postId);
  }
  if (ref.exists(livePostsProvider)) {
    ref.read(livePostsProvider.notifier).remove(postId);
  }
}

final postDeleterProvider = Provider<Future<void> Function(String postId)>(
  (ref) =>
      (id) => deletePost(ref, id),
);
