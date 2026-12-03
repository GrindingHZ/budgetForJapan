import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../l10n/l10n.dart';
import '../../theme/tokens.dart';

/// What the top bar's start button does.
enum TopBarNav { back, close, none }

/// Flat top bar: back arrow or close X, optional centred title, optional
/// right action (usually a [TopBarPill]).
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.nav = TopBarNav.back,
    this.onNav,
    this.title,
    this.leading,
    this.action,
  });

  final TopBarNav nav;

  /// Defaults to popping the route.
  final VoidCallback? onNav;
  final String? title;

  /// Replaces the nav button (e.g. a [BoLuiMark] on sign-up).
  final Widget? leading;
  final Widget? action;

  @override
  Size get preferredSize => const Size.fromHeight(AppSize.control);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final navButton = switch (nav) {
      TopBarNav.none => null,
      TopBarNav.back => IconButton(
        icon: const Icon(PhosphorIconsRegular.arrowLeft),
        tooltip: l.uiBack,
        onPressed: onNav ?? () => Navigator.maybePop(context),
      ),
      TopBarNav.close => IconButton(
        icon: const Icon(PhosphorIconsRegular.x),
        tooltip: l.close,
        onPressed: onNav ?? () => Navigator.maybePop(context),
      ),
    };
    final start =
        leading ??
        navButton ??
        const SizedBox(width: AppSize.controlCompact + AppSpace.s8);
    return Material(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: AppSize.control,
          child: NavigationToolbar(
            leading: Padding(
              padding: EdgeInsets.only(
                left: leading != null ? AppSpace.gutter : AppSpace.s8,
              ),
              child: Center(widthFactor: 1, child: start),
            ),
            middle: title == null
                ? null
                : Text(
                    title!,
                    style: AppText.headline.copyWith(color: c.fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            trailing: action == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: AppSpace.gutter),
                    child: Center(widthFactor: 1, child: action),
                  ),
          ),
        ),
      ),
    );
  }
}

/// A grey pill action for the top bar ("One-time order ▾").
class TopBarPill extends StatelessWidget {
  const TopBarPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.dropdown = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  /// Adds a caret after the label.
  final bool dropdown;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bgSecondary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s12,
            vertical: AppSpace.s8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSize.iconS, color: c.fg),
                const SizedBox(width: AppSpace.s6),
              ],
              Text(label, style: AppText.label1.copyWith(color: c.fg)),
              if (dropdown) ...[
                const SizedBox(width: AppSpace.s4),
                Icon(
                  PhosphorIconsBold.caretDown,
                  size: AppSize.iconS - 4,
                  color: c.fg,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
