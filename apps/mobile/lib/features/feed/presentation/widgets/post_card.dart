import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/category_icons.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/feed_providers.dart';

/// A post (ui-direction Feed): author and time, optional 4:3 photo, caption,
/// the shared payment as a compact cell, reaction pills (BR-PST-02,
/// BR-REA-02). Full-bleed on the screen gutter; the feed separates posts.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    this.onPhotoError,
  });

  final Post post;
  final VoidCallback? onTap;

  /// Tap on a failed photo (the 60-minute link may have run out).
  final VoidCallback? onPhotoError;

  static final _day = DateFormat('d MMM yyyy', 'en_US');
  static final _ago = DateFormat('d MMM, HH:mm', 'en_US');

  /// `2026-11-29` → "29 Nov 2026".
  static String paidOnLabel(String paidOn) {
    final d = DateTime.tryParse(paidOn);
    return d == null ? paidOn : _day.format(d);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final p = post;
    return Material(
      key: Key('post-${p.id}'),
      color: c.bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s16,
            AppSpace.gutter,
            AppSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  UserAvatar(name: p.author.name, photoUrl: p.author.avatarUrl),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.isMine ? l.groupYou(p.author.name) : p.author.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.headline.copyWith(color: c.fg),
                        ),
                        Text(
                          '@${p.author.username} · '
                          '${_ago.format(Myt.wall(p.createdAt))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label2.copyWith(color: c.fgMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (p.photoUrl != null) ...[
                const SizedBox(height: AppSpace.s12),
                PostPhoto(
                  key: Key('post-photo-${p.id}'),
                  url: p.photoUrl!,
                  onRetry: onPhotoError,
                ),
              ],
              if ((p.caption ?? '').isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                Text(p.caption!, style: AppText.body.copyWith(color: c.fg)),
              ],
              const SizedBox(height: AppSpace.s12),
              SharedPaymentCell(
                amountKey: Key('post-amount-${p.id}'),
                amount: p.amount,
                received: p.type == PaymentType.received,
                shop: p.counterpartyName,
                category: p.categoryName,
                canonicalId: p.categoryCanonicalId,
                colorHex: p.colorHex,
                date: paidOnLabel(p.paidOn),
              ),
              const SizedBox(height: AppSpace.s12),
              ReactionBar(post: p),
            ],
          ),
        ),
      ),
    );
  }
}

/// The shared payment snapshot: category icon, shop, category, amount, and
/// Spent/Received with the date. Never the raw notification text.
class SharedPaymentCell extends StatelessWidget {
  const SharedPaymentCell({
    super.key,
    required this.amount,
    required this.received,
    required this.shop,
    required this.category,
    required this.canonicalId,
    required this.colorHex,
    required this.date,
    this.amountKey,
    this.dateKey,
  });

  final Decimal amount;
  final bool received;
  final String shop;
  final String? category;
  final String? canonicalId;
  final String? colorHex;
  final String date;
  final Key? amountKey;
  final Key? dateKey;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final tint = colorHex == null ? c.fgMuted : colorFromHex(colorHex!);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgAlternate,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s12),
        // The shop takes the room (2 lines); the end column is only as wide
        // as the amount.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconCircle.category(CategoryIcons.of(canonicalId), tint: tint),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shop.isEmpty ? l.unknownShop : shop,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headline.copyWith(color: c.fg),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${category ?? l.uncategorized} · ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label2.copyWith(color: c.fgMuted),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          date,
                          key: dateKey,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.money(
                            AppText.label2,
                          ).copyWith(color: c.fgMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.signed(amount, received: received),
                  key: amountKey,
                  style: AppText.money(
                    AppText.headline,
                  ).copyWith(color: received ? c.fgPositive : c.fg),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  received ? l.received : l.spent,
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The 4:3 photo (radius 16) with loading and error states.
class PostPhoto extends StatelessWidget {
  const PostPhoto({super.key, required this.url, this.onRetry});

  final String url;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ColoredBox(
          color: c.bgAlternate,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : const Skeleton(radius: 0),
            errorBuilder: (context, _, _) => InkWell(
              onTap: onRetry,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsRegular.imageBroken,
                        size: AppSize.iconL,
                        color: c.fgMuted,
                      ),
                      const SizedBox(height: AppSpace.s8),
                      Text(
                        l.postPhotoFailed,
                        textAlign: TextAlign.center,
                        style: AppText.label2.copyWith(color: c.fgMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Like, Wow, Same, Ouch, Smart as emoji pills with counts; mine is on the
/// primary wash. Tap sets, tap mine again removes (BR-REA-01).
class ReactionBar extends ConsumerWidget {
  const ReactionBar({super.key, required this.post});

  final Post post;

  static String label(AppLocalizations l, ReactionKind k) => switch (k) {
    ReactionKind.like => l.reactionLike,
    ReactionKind.wow => l.reactionWow,
    ReactionKind.same => l.reactionSame,
    ReactionKind.ouch => l.reactionOuch,
    ReactionKind.smart => l.reactionSmart,
  };

  /// What the pill shows; [label] is what it reads out.
  static String emoji(ReactionKind k) => switch (k) {
    ReactionKind.like => '👍',
    ReactionKind.wow => '😮',
    ReactionKind.same => '🙋',
    ReactionKind.ouch => '😬',
    ReactionKind.smart => '💡',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final overrides = ref.watch(reactionOverridesProvider);
    final r = overrides[post.id] ?? post.reactions;
    return Wrap(
      spacing: AppSpace.s6,
      children: [
        for (final k in ReactionKind.values)
          ReactionPill(
            key: Key('reaction-${post.id}-${k.wire}'),
            emoji: emoji(k),
            label: label(l, k),
            count: r.counts.of(k),
            selected: r.mine == k,
            onTap: () async {
              try {
                await ref.read(reactionOverridesProvider.notifier).tap(post, k);
              } catch (e) {
                if (!context.mounted) return;
                showToast(
                  context,
                  SocialErrors.text(l, e, action: SocialAction.reaction),
                  error: true,
                );
              }
            },
          ),
      ],
    );
  }
}

/// One reaction: emoji and count in a pill; selected = primary wash. The pill
/// is 36 tall inside a 48-tall tap area.
class ReactionPill extends StatelessWidget {
  const ReactionPill({
    super.key,
    required this.emoji,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  /// "Wow 2", or "Wow" with no reactions: what the pill reads out.
  String get text => count > 0 ? '$label $count' : label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
          child: Material(
            color: selected ? c.bgPrimaryWash : Colors.transparent,
            shape: StadiumBorder(
              side: selected ? BorderSide.none : BorderSide(color: c.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 18)),
                    if (count > 0) ...[
                      const SizedBox(width: AppSpace.s4),
                      Text(
                        '$count',
                        style: AppText.money(
                          AppText.label1,
                        ).copyWith(color: selected ? c.fgPrimary : c.fgMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A loading post: author row, caption lines and the payment cell.
class PostSkeleton extends StatelessWidget {
  const PostSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s16,
      AppSpace.gutter,
      AppSpace.s16,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Skeleton.circle(),
            SizedBox(width: AppSpace.s12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 120, height: 14),
                SizedBox(height: AppSpace.s8),
                Skeleton(width: 160, height: 12),
              ],
            ),
          ],
        ),
        SizedBox(height: AppSpace.s16),
        Skeleton(width: 220, height: 14),
        SizedBox(height: AppSpace.s16),
        Skeleton(height: 64, radius: AppRadius.card),
        SizedBox(height: AppSpace.s16),
        Row(
          children: [
            Skeleton(width: 56, height: 32, radius: AppRadius.pill),
            SizedBox(width: AppSpace.s8),
            Skeleton(width: 56, height: 32, radius: AppRadius.pill),
            SizedBox(width: AppSpace.s8),
            Skeleton(width: 56, height: 32, radius: AppRadius.pill),
          ],
        ),
      ],
    ),
  );
}
