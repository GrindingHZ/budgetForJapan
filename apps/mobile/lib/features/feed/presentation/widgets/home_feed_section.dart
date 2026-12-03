import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/feed_providers.dart';
import 'post_card.dart';

/// Home, at the bottom: the newest posts from friends and groups, with See
/// all to the feed. Nothing while loading, signed out, offline or empty: the
/// section only shows when it has something to show.
class HomeFeedSection extends ConsumerWidget {
  const HomeFeedSection({super.key});

  static const shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // Friends' posts only: the user's own have My posts.
    final posts = [
      for (final p in ref.watch(feedControllerProvider).value?.posts ?? [])
        if (!p.isMine) p,
    ];
    if (posts.isEmpty) return const SizedBox.shrink();
    final overrides = ref.watch(reactionOverridesProvider);
    return Column(
      key: const Key('home-feed'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.homeFeedTitle,
          actionLabel: l.seeAll,
          onAction: () => context.go(Routes.socialTab('feed')),
        ),
        for (final p in posts.take(shown))
          ListCell(
            key: Key('home-post-${p.id}'),
            media: UserAvatar(
              name: p.author.name,
              photoUrl: p.author.avatarUrl,
            ),
            title: p.author.name,
            description: (p.caption?.trim().isNotEmpty ?? false)
                ? p.caption!.trim().split('\n').first
                : p.counterpartyName,
            value: Money.rm(p.amount),
            valueDetail: _reactions(overrides[p.id] ?? p.reactions),
            onTap: () => context.pushOnce(Routes.post(p.id)),
          ),
      ],
    );
  }

  /// "👍 2  😮 1": the reactions it has, most first; null when none.
  static String? _reactions(ReactionState r) {
    final have = [
      for (final k in ReactionKind.values)
        if (r.counts.of(k) > 0) (k, r.counts.of(k)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    if (have.isEmpty) return null;
    return have
        .take(3)
        .map((e) => '${ReactionBar.emoji(e.$1)} ${e.$2}')
        .join('  ');
  }
}
