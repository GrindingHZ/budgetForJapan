import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Colour of a [StatusPill].
enum StatusTone { neutral, primary, positive, negative, warning }

/// A small rounded status label ("Tracking payments", "Suggested").
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (tone) {
      StatusTone.neutral => (c.bgSecondary, c.fg),
      StatusTone.primary => (c.bgPrimaryWash, c.fgPrimary),
      StatusTone.positive => (c.bgPositiveWash, c.fgPositive),
      StatusTone.negative => (c.bgNegativeWash, c.fgNegative),
      StatusTone.warning => (c.bgWarningWash, c.fgWarning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s8,
        vertical: AppSpace.s4,
      ),
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSize.iconS - 2, color: fg),
            const SizedBox(width: AppSpace.s4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Red count badge (or dot when [count] is null) over [child].
class NotificationBadge extends StatelessWidget {
  const NotificationBadge({
    super.key,
    required this.child,
    this.count,
    this.show = true,
  });

  final Widget child;
  final int? count;
  final bool show;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!show) return child;
    final text = count == null ? null : (count! > 99 ? '99+' : '$count');
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: text == null ? 2 : -4,
          right: text == null ? 2 : -6,
          child: Container(
            constraints: BoxConstraints(
              minWidth: text == null ? 8 : 18,
              minHeight: text == null ? 8 : 18,
            ),
            padding: text == null
                ? null
                : const EdgeInsets.symmetric(horizontal: AppSpace.s4),
            decoration: ShapeDecoration(
              color: c.bgNegative,
              shape: StadiumBorder(side: BorderSide(color: c.bg, width: 2)),
            ),
            alignment: Alignment.center,
            child: text == null
                ? null
                : Text(
                    text,
                    style: AppText.money(AppText.caption).copyWith(
                      color: c.fgOnPrimary,
                      fontSize: 11,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
