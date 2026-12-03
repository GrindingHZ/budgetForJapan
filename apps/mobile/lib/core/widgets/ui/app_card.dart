import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import 'illustration.dart';

/// How an [AppCard] separates from the screen.
enum AppCardStyle { outlined, filled }

/// A flat card: hairline outline on [BoLuiColors.bg], or filled grey.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.style = AppCardStyle.outlined,
    this.padding = const EdgeInsets.all(AppSpace.s16),
    this.radius = AppRadius.card,
    this.onTap,
  });

  final Widget child;
  final AppCardStyle style;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: style == AppCardStyle.outlined
          ? BorderSide(color: c.line)
          : BorderSide.none,
    );
    return Material(
      color: style == AppCardStyle.filled ? c.bgAlternate : c.bg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A dismissible promo on the grey surface: title, body and link, with an
/// illustration on the right (or an icon above the title).
class PromoCard extends StatelessWidget {
  const PromoCard({
    super.key,
    required this.title,
    this.body,
    this.media,
    this.illustration,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String title;
  final String? body;

  /// An [IconCircle.primary] above the title.
  final Widget? media;

  /// Drawn on the right, Coinbase style; takes precedence over [media].
  final BoLuiIllustration? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Shows the close X when set.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      style: AppCardStyle.filled,
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s8,
        AppSpace.s16,
      ),
      onTap: onAction,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpace.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (media != null && illustration == null) ...[
                    media!,
                    const SizedBox(height: AppSpace.s12),
                  ],
                  Text(title, style: AppText.headline.copyWith(color: c.fg)),
                  if (body != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      body!,
                      style: AppText.label2.copyWith(color: c.fgMuted),
                    ),
                  ],
                  if (actionLabel != null) ...[
                    const SizedBox(height: AppSpace.s12),
                    Text(
                      actionLabel!,
                      style: AppText.label1.copyWith(color: c.fgPrimary),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (illustration != null)
            Padding(
              padding: EdgeInsets.only(
                top: AppSpace.s4,
                right: onDismiss == null ? AppSpace.s8 : 0,
              ),
              child: Illustration(illustration!, size: 72),
            ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              tooltip: context.l10n.uiDismiss,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                PhosphorIconsRegular.x,
                size: AppSize.iconS + 4,
                color: c.fgMuted,
              ),
            ),
        ],
      ),
    );
  }
}
