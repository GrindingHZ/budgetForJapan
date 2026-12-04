import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../posts/domain/entities/post.dart';
import 'feed_providers.dart';

/// My archive (GET /v1/me/posts?state=archived): my posts older than 24
/// hours, newest first, cursor paging. Same page shape as the feed, so it
/// reuses [FeedState].
class ArchiveController extends AsyncNotifier<FeedState> {
  static const pageSize = 20;

  /// Bumped when the list is replaced, so a page loading for the old list is
  /// dropped instead of appended to the new one.
  int _generation = 0;

  @override
  Future<FeedState> build() async {
    _generation++;
    if (!ref.watch(onlineFeaturesEnabledProvider)) return const FeedState();
    final page = await ref
        .read(postsRepositoryProvider)
        .myPosts(MyPostsState.archived, limit: pageSize);
    _remember(page.items);
    return FeedState(posts: page.items, nextCursor: page.nextCursor);
  }

  /// BR-PST-05: my posts tell their payment, so "Also delete the post?"
  /// works for posts made before this install too.
  void _remember(List<Post> posts) {
    final links = ref.read(postLinksRepositoryProvider);
    Future<void> addAll() async {
      for (final p in posts) {
        final paymentId = p.paymentId;
        if (paymentId != null) await links.add(paymentId, p.id);
      }
    }

    addAll().ignore();
  }

  /// Pull to refresh.
  Future<void> refresh() async {
    final generation = ++_generation;
    final FeedPage page;
    try {
      page = await ref
          .read(postsRepositoryProvider)
          .myPosts(MyPostsState.archived, limit: pageSize);
    } catch (_) {
      final cur = ref.mounted && generation == _generation ? state.value : null;
      if (cur != null && cur.loadingMore) {
        state = AsyncData(cur.copyWith(loadingMore: false));
      }
      rethrow;
    }
    if (!ref.mounted || generation != _generation) return;
    _remember(page.items);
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
          .myPosts(
            MyPostsState.archived,
            cursor: s.nextCursor,
            limit: pageSize,
          );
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

  /// A deleted post leaves the list at once.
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

/// Alive while the archive is open; deleting a post anywhere (the row's
/// menu or the post screen) takes it out of the list.
final archiveControllerProvider =
    AsyncNotifierProvider.autoDispose<ArchiveController, FeedState>(
      ArchiveController.new,
    );

/// My live posts (under 24 hours) for the "Your posts" strip on the feed:
/// one page is plenty for a day. Refreshed with the feed; a deleted post
/// leaves at once.
class LivePostsController extends AsyncNotifier<List<Post>> {
  static const limit = 50;

  @override
  Future<List<Post>> build() async {
    ref.watch(sessionUserIdProvider);
    ref.watch(accountDataGenerationProvider);
    if (!ref.watch(onlineFeaturesEnabledProvider)) return const [];
    final page = await ref
        .read(postsRepositoryProvider)
        .myPosts(MyPostsState.live, limit: limit);
    return page.items;
  }

  void remove(String postId) {
    final posts = state.value;
    if (posts == null) return;
    state = AsyncData([
      for (final p in posts)
        if (p.id != postId) p,
    ]);
  }
}

final livePostsProvider =
    AsyncNotifierProvider<LivePostsController, List<Post>>(
      LivePostsController.new,
    );
