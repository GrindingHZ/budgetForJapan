import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';
import 'status_pill.dart';

/// An icon action for [TopSearchBar], with an optional red badge.
class TopBarIcon extends StatelessWidget {
  const TopBarIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = false,
    this.badgeCount,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Shows a dot, or [badgeCount] when set.
  final bool badge;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: NotificationBadge(
      show: badge || badgeCount != null,
      count: badgeCount,
      child: Icon(icon, size: AppSize.iconM),
    ),
  );
}

/// Home top row: optional start icon, grey search pill, then icon actions.
class TopSearchBar extends StatelessWidget implements PreferredSizeWidget {
  const TopSearchBar({
    super.key,
    required this.hint,
    required this.onSearch,
    this.leading,
    this.actions = const [],
  });

  final String hint;
  final VoidCallback onSearch;

  /// e.g. a [TopBarIcon] or an avatar.
  final Widget? leading;
  final List<Widget> actions;

  /// The row's height under the status bar; other tabs' top rows match it.
  static const height = AppSize.control + 8;

  /// From the last action to the screen edge.
  static const actionsEndPadding = AppSpace.s8;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: preferredSize.height,
          child: Padding(
            padding: EdgeInsets.only(
              left: leading == null ? AppSpace.gutter : AppSpace.s8,
              right: actions.isEmpty ? AppSpace.gutter : actionsEndPadding,
            ),
            child: Row(
              children: [
                ?leading,
                Expanded(
                  child: Material(
                    color: c.bgAlternate,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onSearch,
                      child: SizedBox(
                        height: AppSpace.s40,
                        child: Row(
                          children: [
                            const SizedBox(width: AppSpace.s12),
                            Icon(
                              PhosphorIconsRegular.magnifyingGlass,
                              size: AppSize.iconS + 2,
                              color: c.fgMuted,
                            ),
                            const SizedBox(width: AppSpace.s8),
                            Expanded(
                              child: Text(
                                hint,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.label2.copyWith(
                                  color: c.fgMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (actions.isNotEmpty) const SizedBox(width: AppSpace.s4),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
