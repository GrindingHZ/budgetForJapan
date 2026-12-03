import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// One destination of [AppNavigationBar]; [label] is for screen readers.
@immutable
class AppNavItem {
  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.key,
  });

  /// Phosphor regular weight.
  final IconData icon;

  /// Phosphor fill weight.
  final IconData selectedIcon;
  final String label;
  final Key? key;
}

/// Bottom navigation with icons only: the selected icon is filled, primary,
/// on a wash circle.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bg,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavButton(
                      key: items[i].key,
                      item: items[i],
                      selected: i == selectedIndex,
                      onTap: () => onSelected(i),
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

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: item.label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.moderate1,
              curve: AppMotion.global,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? c.bgPrimaryWash : Colors.transparent,
              ),
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: AppSize.iconM + 2,
                color: selected ? c.fgPrimary : c.fgMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
