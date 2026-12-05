import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/media/photo_viewer.dart';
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

/// A post (ui-direction Feed): author and time, optional photo, caption,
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
                  cacheKey: p.id,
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

/// The post photo (radius 16) at its own shape, between landscape 1.91:1
/// and portrait 4:5 (Instagram's range); 4:5 until its size is known. Tap
/// opens it full screen; a failed one offers [onRetry].
class PostPhoto extends StatefulWidget {
  const PostPhoto({super.key, required this.url, this.cacheKey, this.onRetry});

  final String url;

  /// Remembers the shape across rebuilds and fresh links (the post id).
  final String? cacheKey;
  final VoidCallback? onRetry;

  static const minAspect = 4 / 5;
  static const maxAspect = 1.91;

  static final _aspects = <String, double>{};

  /// [width] x [height] fitted to the range.
  static double aspectOf(int width, int height) => height <= 0
      ? minAspect
      : (width / height).clamp(minAspect, maxAspect).toDouble();

  @override
  State<PostPhoto> createState() => _PostPhotoState();
}

class _PostPhotoState extends State<PostPhoto> {
  final _heroTag = Object();
  ImageStream? _stream;
  late final _listener = ImageStreamListener(_onImage, onError: _onError);
  double? _aspect;
  bool _loaded = false;

  NetworkImage get _image => NetworkImage(widget.url);

  @override
  void initState() {
    super.initState();
    _aspect = PostPhoto._aspects[widget.cacheKey ?? widget.url];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(PostPhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _loaded = false;
      _resolve();
    }
  }

  void _resolve() {
    final next = _image.resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool _) {
    final a = PostPhoto.aspectOf(info.image.width, info.image.height);
    info.dispose();
    final key = widget.cacheKey ?? widget.url;
    if (PostPhoto._aspects.length > 300) PostPhoto._aspects.clear();
    PostPhoto._aspects[key] = a;
    if (mounted) {
      setState(() {
        _aspect = a;
        _loaded = true;
      });
    }
  }

  void _onError(Object _, StackTrace? _) {
    if (mounted) setState(() => _loaded = false);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final aspect = _aspect ?? PostPhoto.minAspect;
    return Semantics(
      button: _loaded,
      label: l.postPhotoOpen,
      child: GestureDetector(
        onTap: _loaded
            ? () => showPhotoViewer(context, image: _image, heroTag: _heroTag)
            : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.moderate1,
            curve: AppMotion.global,
            alignment: Alignment.topCenter,
            child: AspectRatio(
              aspectRatio: aspect,
              child: ColoredBox(
                color: c.bgAlternate,
                child: Hero(
                  tag: _heroTag,
                  child: Image(
                    image: _image,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    loadingBuilder: (context, child, progress) =>
                        progress == null ? child : const Skeleton(radius: 0),
                    errorBuilder: (context, _, _) => InkWell(
                      onTap: widget.onRetry,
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
                                style: AppText.label2.copyWith(
                                  color: c.fgMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

/// A small rounded square of a post photo, in place of the category icon
/// on my posts. Tap opens it full screen.
class PostPhotoThumb extends StatefulWidget {
  const PostPhotoThumb({super.key, required this.url, this.size = 40});

  final String url;
  final double size;

  @override
  State<PostPhotoThumb> createState() => _PostPhotoThumbState();
}

class _PostPhotoThumbState extends State<PostPhotoThumb> {
  final _heroTag = Object();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final image = NetworkImage(widget.url);
    return Semantics(
      button: true,
      label: context.l10n.postPhotoOpen,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showPhotoViewer(context, image: image, heroTag: _heroTag),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.size / 4),
          child: SizedBox.square(
            dimension: widget.size,
            child: ColoredBox(
              color: c.bgAlternate,
              child: Hero(
                tag: _heroTag,
                child: Image(
                  image: image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    PhosphorIconsRegular.imageBroken,
                    size: AppSize.iconS,
                    color: c.fgMuted,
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
