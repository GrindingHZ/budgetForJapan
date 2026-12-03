import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/feed_providers.dart';
import '../widgets/post_card.dart';

/// Feed (spec 10.1, BR-PST-06/07): friends' and groups' posts, newest first,
/// pull to refresh and cursor paging.
class FeedTab extends StatelessWidget {
  const FeedTab({super.key});

  @override
  Widget build(BuildContext context) => const OnlineGate(child: _FeedBody());
}

class _FeedBody extends ConsumerWidget {
  const _FeedBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final feed = ref.watch(feedControllerProvider);
    final ctrl = ref.read(feedControllerProvider.notifier);

    Future<void> refresh() async {
      try {
        await ctrl.refresh();
      } catch (e) {
        if (!context.mounted) return;
        showToast(context, SocialErrors.text(l, e), error: true);
      }
    }

    final s = feed.value;
    if (s == null) {
      // Riverpod retries a failed load on its own and reports that as
      // loading-with-error; show the error, not an endless skeleton.
      return switch (feed) {
        AsyncValue(:final error?) => SocialErrorView(
          key: const Key('feed-error'),
          title: l.feedLoadFailed,
          message: SocialErrors.text(l, error),
          onRetry: () => ref.invalidate(feedControllerProvider),
        ),
        _ => ListView(
          key: const Key('feed-loading'),
          physics: const NeverScrollableScrollPhysics(),
          children: const [PostSkeleton(), PostSkeleton()],
        ),
      };
    }
    if (s.posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            EmptyState(
              key: const Key('feed-empty'),
              icon: PhosphorIconsRegular.newspaper,
              title: l.feedEmptyTitle,
              body: l.feedEmpty,
            ),
          ],
        ),
      );
    }
    final extra = s.hasMore || s.moreError != null ? 1 : 0;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.separated(
        key: const Key('feed-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        itemCount: s.posts.length + extra,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          thickness: 1,
          indent: AppSpace.gutter,
          endIndent: AppSpace.gutter,
          color: c.line,
        ),
        itemBuilder: (context, i) {
          if (i >= s.posts.length) {
            if (s.moreError != null) {
              return Padding(
                padding: const EdgeInsets.all(AppSpace.s16),
                child: Center(
                  child: SecondaryButton(
                    key: const Key('feed-more-retry'),
                    label: l.socialRetry,
                    compact: true,
                    expand: false,
                    onPressed: ctrl.loadMore,
                  ),
                ),
              );
            }
            // The last row asks for the next page.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ctrl.loadMore();
            });
            return const PostSkeleton();
          }
          final p = s.posts[i];
          return PostCard(
            post: p,
            onTap: () => context.pushOnce(Routes.post(p.id)),
            onPhotoError: refresh,
          );
        },
      ),
    );
  }
}
