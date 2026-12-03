import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/online_gate.dart';
import '../../../../core/widgets/social_errors.dart';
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
    final c = BoLuiColors.of(context);
    final feed = ref.watch(feedControllerProvider);
    final ctrl = ref.read(feedControllerProvider.notifier);

    Future<void> refresh() async {
      try {
        await ctrl.refresh();
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(SocialErrors.text(l, e))));
      }
    }

    final s = feed.value;
    if (s == null) {
      return switch (feed) {
        AsyncError(:final error) => SocialErrorView(
          message: SocialErrors.text(l, error),
          onRetry: () => ref.invalidate(feedControllerProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
    }
    if (s.posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.all(BoLuiSpace.l),
              child: Text(
                l.feedEmpty,
                key: const Key('feed-empty'),
                textAlign: TextAlign.center,
                style: BoLuiType.body.copyWith(color: c.muted),
              ),
            ),
          ],
        ),
      );
    }
    final extra = s.hasMore || s.moreError != null ? 1 : 0;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.builder(
        key: const Key('feed-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: BoLuiSpace.xl),
        itemCount: s.posts.length + extra,
        itemBuilder: (context, i) {
          if (i >= s.posts.length) {
            if (s.moreError != null) {
              return Center(
                child: TextButton(
                  key: const Key('feed-more-retry'),
                  onPressed: ctrl.loadMore,
                  child: Text(l.socialRetry),
                ),
              );
            }
            // The last row asks for the next page.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ctrl.loadMore();
            });
            return const Padding(
              padding: EdgeInsets.all(BoLuiSpace.m),
              child: Center(child: CircularProgressIndicator()),
            );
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
