import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

enum _Variant { primary, secondary, tertiary }

/// The one main action of a screen: filled primary pill, 56 tall.
class PrimaryButton extends _AppButton {
  const PrimaryButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.loading,
    super.loadingLabel,
    super.icon,
    super.expand,
    super.compact,
  }) : super(variant: _Variant.primary);
}

/// A secondary action: grey pill; [destructive] turns the label red.
class SecondaryButton extends _AppButton {
  const SecondaryButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.loading,
    super.loadingLabel,
    super.icon,
    super.expand,
    super.compact,
    super.destructive,
  }) : super(variant: _Variant.secondary);
}

/// A text-only action in the primary colour ("Go back").
class TertiaryButton extends _AppButton {
  const TertiaryButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.loading,
    super.loadingLabel,
    super.icon,
    super.expand = false,
    super.compact,
    super.destructive,
  }) : super(variant: _Variant.tertiary);
}

/// Two equal-width buttons side by side.
class ButtonPair extends StatelessWidget {
  const ButtonPair({super.key, required this.primary, required this.secondary});

  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: primary),
      const SizedBox(width: AppSpace.s12),
      Expanded(child: secondary),
    ],
  );
}

class _AppButton extends StatelessWidget {
  const _AppButton({
    super.key,
    required this.variant,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel,
    this.icon,
    this.expand = true,
    this.compact = false,
    this.destructive = false,
  });

  final _Variant variant;
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Shows a spinner in place of the label and ignores taps.
  final bool loading;

  /// Shown beside the spinner while [loading] ("Deleting…"), so a long task
  /// says what it is doing; without it the spinner stands alone.
  final String? loadingLabel;
  final IconData? icon;

  /// Fills the available width (needs a bounded parent).
  final bool expand;

  /// 40 tall instead of 56.
  final bool compact;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = destructive ? c.fgNegative : null;
    final (bg, fg, disabledBg, disabledFg) = switch (variant) {
      _Variant.primary => (
        c.bgPrimary,
        c.fgOnPrimary,
        c.bgPrimaryDisabled,
        c.fgOnPrimary,
      ),
      _Variant.secondary => (
        c.bgSecondary,
        accent ?? c.fg,
        c.bgSecondary,
        c.fgMuted.withValues(alpha: 0.6),
      ),
      _Variant.tertiary => (
        Colors.transparent,
        accent ?? c.fgPrimary,
        Colors.transparent,
        c.fgMuted.withValues(alpha: 0.6),
      ),
    };
    final height = compact ? AppSize.controlCompact : AppSize.control;
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? disabledBg : bg,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? disabledFg : fg,
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.pressed)
            ? (variant == _Variant.primary
                  ? c.bgPrimaryPressed
                  : fg.withValues(alpha: 0.1))
            : null,
      ),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 64, height),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: compact ? AppSpace.s16 : AppSpace.s24),
      ),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      textStyle: WidgetStatePropertyAll(
        compact ? AppText.label1 : AppText.headline,
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: compact ? AppSize.iconS : 20),
          const SizedBox(width: AppSpace.s8),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    return IgnorePointer(
      ignoring: loading,
      child: FilledButton(
        onPressed: onPressed,
        style: style,
        child: loading && loadingLabel != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Flexible(
                    child: Text(
                      loadingLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : loading
            ? Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 0,
                    alwaysIncludeSemantics: true,
                    child: content,
                  ),
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: onPressed == null ? disabledFg : fg,
                    ),
                  ),
                ],
              )
            : content,
      ),
    );
  }
}
