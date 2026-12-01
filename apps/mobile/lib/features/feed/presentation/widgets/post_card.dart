import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/social_errors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../posts/domain/entities/post.dart';
import '../providers/feed_providers.dart';

/// A post card (ui-direction Feed): author row, amount + shop + category
/// chip, optional 4:3 photo, caption, reaction pills (BR-PST-02, BR-REA-02).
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
    final c = BoLuiColors.of(context);
    final p = post;
    final received = p.type == PaymentType.received;
    final color = p.colorHex == null ? null : colorFromHex(p.colorHex!);
    return Card(
      key: Key('post-${p.id}'),
      margin: const EdgeInsets.symmetric(
        horizontal: BoLuiSpace.m,
        vertical: BoLuiSpace.s,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BoLuiSpace.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(name: p.author.name),
                  const SizedBox(width: BoLuiSpace.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.isMine ? l.groupYou(p.author.name) : p.author.name,
                          style: BoLuiType.label,
                        ),
                        Text(
                          '@${p.author.username} · '
                          '${_ago.format(Myt.wall(p.createdAt))}',
                          style: BoLuiType.caption.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BoLuiSpace.m),
              Text(
                Money.signed(p.amount, received: received),
                key: Key('post-amount-${p.id}'),
                style: BoLuiType.display.copyWith(
                  fontSize: 28,
                  color: received ? c.received : c.spent,
                ),
              ),
              Text(
                p.counterpartyName.isEmpty ? l.unknownShop : p.counterpartyName,
                style: BoLuiType.title.copyWith(fontSize: 17),
              ),
              const SizedBox(height: BoLuiSpace.s),
              Wrap(
                spacing: BoLuiSpace.s,
                runSpacing: BoLuiSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: CircleAvatar(
                      radius: 5,
                      backgroundColor: color ?? c.muted,
                    ),
                    label: Text(p.categoryName ?? l.uncategorized),
                  ),
                  Text(
                    received ? l.received : l.spent,
                    style: BoLuiType.caption.copyWith(color: c.muted),
                  ),
                  Text(
                    paidOnLabel(p.paidOn),
                    style: BoLuiType.caption.copyWith(color: c.muted),
                  ),
                ],
              ),
              if (p.photoUrl != null) ...[
                const SizedBox(height: BoLuiSpace.s),
                PostPhoto(
                  key: Key('post-photo-${p.id}'),
                  url: p.photoUrl!,
                  onRetry: onPhotoError,
                ),
              ],
              if ((p.caption ?? '').isNotEmpty) ...[
                const SizedBox(height: BoLuiSpace.s),
                Text(p.caption!, style: BoLuiType.body),
              ],
              const SizedBox(height: BoLuiSpace.s),
              ReactionBar(post: p),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 4:3 photo with loading and error states.
class PostPhoto extends StatelessWidget {
  const PostPhoto({super.key, required this.url, this.onRetry});

  final String url;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    final l = context.l10n;
    return ClipRRect(
      borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ColoredBox(
          color: c.surfaceVariant,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
            errorBuilder: (context, _, _) => InkWell(
              onTap: onRetry,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.broken_image_outlined, color: c.muted),
                    const SizedBox(height: BoLuiSpace.xs),
                    Text(
                      l.postPhotoFailed,
                      style: BoLuiType.caption.copyWith(color: c.muted),
                    ),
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

/// like, wow, same, ouch, smart as text pills with counts; mine is
/// highlighted. Tap sets, tap mine again removes (BR-REA-01).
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final overrides = ref.watch(reactionOverridesProvider);
    final r = overrides[post.id] ?? post.reactions;
    return Wrap(
      spacing: BoLuiSpace.xs,
      runSpacing: BoLuiSpace.xs,
      children: [
        for (final k in ReactionKind.values)
          ChoiceChip(
            key: Key('reaction-${post.id}-${k.wire}'),
            visualDensity: VisualDensity.compact,
            showCheckmark: false,
            selected: r.mine == k,
            selectedColor: c.primary.withValues(alpha: 0.18),
            label: Text(
              r.counts.of(k) > 0
                  ? '${label(l, k)} ${r.counts.of(k)}'
                  : label(l, k),
              style: BoLuiType.caption.copyWith(
                color: r.mine == k ? c.primary : c.ink,
                fontWeight: r.mine == k ? FontWeight.w700 : null,
              ),
            ),
            onSelected: (_) async {
              try {
                await ref.read(reactionOverridesProvider.notifier).tap(post, k);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      SocialErrors.text(l, e, action: SocialAction.reaction),
                    ),
                  ),
                );
              }
            },
          ),
      ],
    );
  }
}
