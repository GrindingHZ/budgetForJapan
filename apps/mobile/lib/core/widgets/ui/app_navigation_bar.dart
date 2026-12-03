import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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

/// A live status the island grows to show above the tabs, like a Live
/// Activity in Apple's Dynamic Island.
@immutable
class AppNavStatus {
  const AppNavStatus({
    required this.label,
    required this.actionLabel,
    required this.onTap,
    this.key,
  });

  final String label;
  final String actionLabel;
  final VoidCallback onTap;
  final Key? key;
}

/// Bottom navigation as a floating island: a dark capsule with icon-only
/// tabs. The selected tab is a filled icon on a green circle. With a
/// [status], the island morphs taller and shows it above the tabs.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.status,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final AppNavStatus? status;

  static const _tabsHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final island = dark ? DarkSpectrum.gray10 : LightSpectrum.gray100;
    final status = this.status;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s16,
            AppSpace.s4,
            AppSpace.s16,
            AppSpace.s4,
          ),
          child: Material(
            color: island,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_tabsHeight / 2),
              side: dark ? BorderSide(color: c.line) : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: AnimatedSize(
              duration: AppMotion.slow1,
              curve: AppMotion.global,
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status != null) _StatusRow(status: status),
                  SizedBox(
                    height: _tabsHeight,
                    child: Stack(
                      children: [
                        // One green circle that glides to the selected tab.
                        AnimatedAlign(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : AppMotion.slow1,
                          // A slight overshoot, like a spring settling.
                          curve: const Cubic(0.25, 1.12, 0.35, 1),
                          alignment: Alignment(
                            items.length < 2
                                ? 0
                                : -1 + 2 * selectedIndex / (items.length - 1),
                            0,
                          ),
                          child: FractionallySizedBox(
                            widthFactor: 1 / items.length,
                            child: Center(
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c.bgPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.status});

  final AppNavStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const fg = Colors.white;
    return Semantics(
      button: true,
      label: status.label,
      excludeSemantics: true,
      child: InkWell(
        key: status.key,
        onTap: status.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s16,
            AppSpace.s12,
            AppSpace.s4,
          ),
          child: Row(
            children: [
              const _LiveDot(),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Text(
                  status.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline.copyWith(color: fg),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s12,
                  vertical: AppSpace.s6,
                ),
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      status.actionLabel,
                      style: AppText.label1.copyWith(color: fg),
                    ),
                    const SizedBox(width: AppSpace.s4),
                    const Icon(
                      PhosphorIconsBold.caretRight,
                      size: AppSize.iconS,
                      color: fg,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A green dot that pulses three times when the status appears, then holds.
class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  static const _pulses = 3;

  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.slow4 * _pulses,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) &&
        _controller.value == 1 &&
        !_controller.isAnimating) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final t = (_controller.value * _pulses) % 1;
      final dim = _controller.value == 1 ? 0.0 : (t < 0.5 ? t : 1 - t) * 1.1;
      return Opacity(opacity: 1 - dim, child: child);
    },
    child: Container(
      width: 10,
      height: 10,
      decoration: const BoxDecoration(
        color: LightSpectrum.green30,
        shape: BoxShape.circle,
      ),
    ),
  );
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
    return Semantics(
      label: item.label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.moderate2,
              curve: AppMotion.global,
              width: 44,
              height: 44,
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: AppSize.iconM + 2,
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.62),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
