import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../widgets/ui/ui.dart';
import 'app_lifecycle.dart';

/// The icons-only bottom navigation with the 5 destinations
/// (ui-direction.md): Home, Activity, Plan, Social, Me.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AppLifecycleGate(
      child: Scaffold(
        body: shell,
        bottomNavigationBar: AppNavigationBar(
          key: const Key('nav-bar'),
          selectedIndex: shell.currentIndex,
          onSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          items: [
            AppNavItem(
              key: const Key('nav-home'),
              icon: PhosphorIconsRegular.house,
              selectedIcon: PhosphorIconsFill.house,
              label: l.navHome,
            ),
            AppNavItem(
              key: const Key('nav-activity'),
              icon: PhosphorIconsRegular.receipt,
              selectedIcon: PhosphorIconsFill.receipt,
              label: l.navActivity,
            ),
            AppNavItem(
              key: const Key('nav-plan'),
              icon: PhosphorIconsRegular.chartPieSlice,
              selectedIcon: PhosphorIconsFill.chartPieSlice,
              label: l.navPlan,
            ),
            AppNavItem(
              key: const Key('nav-social'),
              icon: PhosphorIconsRegular.usersThree,
              selectedIcon: PhosphorIconsFill.usersThree,
              label: l.navSocial,
            ),
            AppNavItem(
              key: const Key('nav-me'),
              icon: PhosphorIconsRegular.userCircle,
              selectedIcon: PhosphorIconsFill.userCircle,
              label: l.navMe,
            ),
          ],
        ),
      ),
    );
  }
}
