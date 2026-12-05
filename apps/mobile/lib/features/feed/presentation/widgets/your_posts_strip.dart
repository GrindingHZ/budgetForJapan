import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/my_posts_providers.dart';
import 'post_card.dart';

/// "Your posts" at the top of the feed: my posts of the last 24 hours as a
/// row of small cards with the time left and the reactions so far. Tap opens
/// the post (delete is there). Nothing shows when I have no live post or
/// while they load.
class YourPostsStrip extends ConsumerWidget {
  const YourPostsStrip({super.key});

  static const _cardWidth = 156.0;
  static const _height = 148.0;

  /// "18h left", or "45m left" in the last hour.
  static String timeLeftLabel(AppLocalizations l, Duration left) =>
      left.inHours >= 1
      ? l.postHoursLeft(left.inHours)
      : l.postMinutesLeft(left.inMinutes < 1 ? 1 : left.inMinutes);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final now = ref.watch(clockProvider).now();
    final posts = [
      for (final p in ref.watch(livePostsProvider).value ?? const <Post>[])
        if (PostRules.timeLeft(now, p.visibleUntil) > Duration.zero) p,
    ];
    if (posts.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('your-posts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.yourPostsTitle),
        SizedBox(
          height: _height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            itemCount: posts.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s12),
            itemBuilder: (context, i) => _LiveCard(
              post: posts[i],
              left: PostRules.timeLeft(now, posts[i].visibleUntil),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        Divider(
          height: 1,
          thickness: 1,
          indent: AppSpace.gutter,
          endIndent: AppSpace.gutter,
          color: c.line,
        ),
      ],
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.post, required this.left});

  final Post post;
  final Duration left;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final p = post;
    final received = p.type == PaymentType.received;
    final tint = p.colorHex == null ? c.fgMuted : colorFromHex(p.colorHex!);
    final counts = p.reactions.counts;
    // The three most given reactions fit the card.
    final got = [
      for (final k in ReactionKind.values)
        if (counts.of(k) > 0) k,
    ]..sort((a, b) => counts.of(b).compareTo(counts.of(a)));
    if (got.length > 3) got.removeRange(3, got.length);
    final timeLeft = YourPostsStrip.timeLeftLabel(l, left);
    return SizedBox(
      width: YourPostsStrip._cardWidth,
      child: Material(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('your-post-${p.id}'),
          onTap: () => context.pushOnce(Routes.post(p.id)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (p.photoUrl != null)
                      PostPhotoThumb(
                        key: Key('your-post-photo-${p.id}'),
                        url: p.photoUrl!,
                        size: 32,
                      )
                    else
                      IconCircle.category(
                        CategoryIcons.of(p.categoryCanonicalId),
                        tint: tint,
                        size: 32,
                      ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            PhosphorIconsRegular.clock,
                            size: AppSize.iconS - 2,
                            color: c.fgMuted,
                          ),
                          const SizedBox(width: AppSpace.s4),
                          Flexible(
                            child: Text(
                              timeLeft,
                              key: Key('your-post-left-${p.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.money(
                                AppText.caption,
                              ).copyWith(color: c.fgMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s12),
                Text(
                  p.counterpartyName.isEmpty
                      ? l.unknownShop
                      : p.counterpartyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label1.copyWith(color: c.fg),
                ),
                Text(
                  Money.signed(p.amount, received: received),
                  style: AppText.money(
                    AppText.label2,
                  ).copyWith(color: received ? c.fgPositive : c.fgMuted),
                ),
                const Spacer(),
                if (got.isEmpty)
                  Text(
                    l.myPostsNoReactions,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: c.fgMuted),
                  )
                else
                  Semantics(
                    label: [
                      for (final k in got)
                        '${ReactionBar.label(l, k)} ${counts.of(k)}',
                    ].join(', '),
                    excludeSemantics: true,
                    child: Row(
                      key: Key('your-post-reactions-${p.id}'),
                      children: [
                        for (final (i, k) in got.indexed) ...[
                          if (i > 0) const SizedBox(width: AppSpace.s8),
                          Text(
                            ReactionBar.emoji(k),
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: AppSpace.s2),
                          Text(
                            '${counts.of(k)}',
                            style: AppText.money(
                              AppText.label2,
                            ).copyWith(color: c.fg),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
