import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../di/app_state.dart';
import '../l10n/l10n.dart';
import '../widgets/ui/ui.dart';
import 'app_lifecycle.dart';
import 'push_once.dart';
import 'routes.dart';
import 'tab_reselect.dart';

/// The icons-only bottom navigation with the 5 destinations
/// (ui-direction.md): Home, Activity, Plan, Social, Me.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final home = shell.currentIndex == 0;
    final waiting = ref.watch(waitingCountProvider).value ?? 0;
    return AppLifecycleGate(
      // Back on another tab goes Home first; only Home leaves the app.
      child: PopScope(
        canPop: home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !home) shell.goBranch(0);
        },
        child: Scaffold(
          // A tab's own navigator reports "nothing to pop" after the shell
          // did; off Home the shell still handles Back, so say so (Android
          // otherwise closes the app without asking Flutter).
          body: NotificationListener<NavigationNotification>(
            onNotification: (n) {
              if (home || n.canHandlePop) return false;
              const NavigationNotification(
                canHandlePop: true,
              ).dispatch(context);
              return true;
            },
            child: shell,
          ),
          bottomNavigationBar: AppNavigationBar(
            key: const Key('nav-bar'),
            selectedIndex: shell.currentIndex,
            onSelected: (i) => _select(ref, i),
            status: waiting > 0
                ? AppNavStatus(
                    key: const Key('nav-status'),
                    label: l.waitingCount(waiting),
                    actionLabel: l.homeCheck,
                    onTap: () => context.pushOnce(Routes.checkPayments),
                  )
                : null,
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
      ),
    );
  }

  /// The open tab again: back to its root screen, or at the root, its list
  /// to the top (iOS, Instagram).
  void _select(WidgetRef ref, int i) {
    if (i != shell.currentIndex) return shell.goBranch(i);
    final nav = shell.route.branches[i].navigatorKey.currentState;
    if (nav != null && nav.canPop()) return nav.popUntil((r) => r.isFirst);
    ref.read(tabReselectProvider.notifier).reselect(i);
  }
}
