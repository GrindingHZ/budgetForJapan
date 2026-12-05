import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../posts/domain/entities/post.dart';
import 'post_card.dart';

/// One of my archived posts as a compact row: the payment (category, shop,
/// amount), when it was shared, the caption's first line, who it went to
/// and the reactions it got. Tap opens the post; [onMore] opens its options.
class MyPostRow extends StatelessWidget {
  const MyPostRow({
    super.key,
    required this.post,
    required this.audience,
    required this.date,
    required this.onTap,
    required this.onMore,
  });

  final Post post;

  /// "Friends, Housemates PJ" (built by the screen from my groups).
  final String audience;

  /// When it was shared, e.g. "29 Nov, 17:57".
  final String date;
  final VoidCallback onTap;
  final VoidCallback onMore;

  /// The first non-empty line of [caption], or null.
  static String? firstLine(String? caption) {
    for (final line in (caption ?? '').split('\n')) {
      final t = line.trim();
      if (t.isNotEmpty) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final p = post;
    final received = p.type == PaymentType.received;
    final tint = p.colorHex == null ? c.fgMuted : colorFromHex(p.colorHex!);
    final caption = firstLine(p.caption);
    final muted = AppText.label2.copyWith(color: c.fgMuted);
    return Material(
      color: c.bg,
      child: InkWell(
        key: Key('my-post-${p.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s16,
            AppSpace.s4,
            AppSpace.s16,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.photoUrl != null)
                PostPhotoThumb(
                  key: Key('my-post-photo-${p.id}'),
                  url: p.photoUrl!,
                )
              else
                IconCircle.category(
                  CategoryIcons.of(p.categoryCanonicalId),
                  tint: tint,
                ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            p.counterpartyName.isEmpty
                                ? l.unknownShop
                                : p.counterpartyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.headline.copyWith(color: c.fg),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Text(
                          Money.signed(p.amount, received: received),
                          key: Key('my-post-amount-${p.id}'),
                          style: AppText.money(
                            AppText.headline,
                          ).copyWith(color: received ? c.fgPositive : c.fg),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.categoryName ?? l.uncategorized,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Text(
                          date,
                          key: Key('my-post-date-${p.id}'),
                          style: AppText.money(
                            AppText.label2,
                          ).copyWith(color: c.fgMuted),
                        ),
                      ],
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: AppSpace.s8),
                      Text(
                        caption,
                        key: Key('my-post-caption-${p.id}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label1.copyWith(
                          color: c.fg,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.s8),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            label: l.myPostsSharedWith(audience),
                            excludeSemantics: true,
                            child: Row(
                              children: [
                                Icon(
                                  PhosphorIconsRegular.usersThree,
                                  size: AppSize.iconS,
                                  color: c.fgMuted,
                                ),
                                const SizedBox(width: AppSpace.s4),
                                Flexible(
                                  child: Text(
                                    audience,
                                    key: Key('my-post-audience-${p.id}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _Reactions(post: p),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('my-post-more-${p.id}'),
                tooltip: l.myPostsOptions,
                onPressed: onMore,
                icon: Icon(
                  PhosphorIconsBold.dotsThreeVertical,
                  size: AppSize.iconS + 4,
                  color: c.fgMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reactions with at least one, emoji then count; read out as words.
class _Reactions extends StatelessWidget {
  const _Reactions({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final counts = post.reactions.counts;
    final got = [
      for (final k in ReactionKind.values)
        if (counts.of(k) > 0) k,
    ];
    if (got.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: [
        for (final k in got) '${ReactionBar.label(l, k)} ${counts.of(k)}',
      ].join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpace.s8),
        child: Row(
          key: Key('my-post-reactions-${post.id}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, k) in got.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpace.s8),
              Text(ReactionBar.emoji(k), style: const TextStyle(fontSize: 14)),
              const SizedBox(width: AppSpace.s2),
              Text(
                '${counts.of(k)}',
                style: AppText.money(AppText.label2).copyWith(color: c.fgMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A loading row: icon, two lines and the meta line.
class MyPostSkeleton extends StatelessWidget {
  const MyPostSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(
      horizontal: AppSpace.gutter,
      vertical: AppSpace.s16,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton.circle(),
        SizedBox(width: AppSpace.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 160, height: 14),
              SizedBox(height: AppSpace.s8),
              Skeleton(width: 110, height: 12),
              SizedBox(height: AppSpace.s12),
              Skeleton(width: 200, height: 12),
            ],
          ),
        ),
      ],
    ),
  );
}
