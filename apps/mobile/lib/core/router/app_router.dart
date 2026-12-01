import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/account_screen.dart';
import '../../features/auth/presentation/screens/auth_flow_screen.dart';
import '../../features/budget/presentation/screens/plan_screen.dart';
import '../../features/capture/presentation/notification_log/notification_log_screen.dart';
import '../../features/capture/presentation/payment_apps/payment_apps_screen.dart';
import '../../features/categories/presentation/screens/categories_screen.dart';
import '../../features/check_payments/presentation/screens/check_payments_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/payments/presentation/screens/activity_link.dart';
import '../../features/payments/presentation/screens/activity_screen.dart';
import '../../features/payments/presentation/screens/add_payment_screen.dart';
import '../../features/payments/presentation/screens/payment_detail_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/me_screen.dart';
import '../../features/settings/presentation/screens/my_accounts_screen.dart';
import '../../features/settings/presentation/screens/troubleshooting_screen.dart';
import '../../features/social/presentation/social_screen.dart';
import '../../features/sync/presentation/screens/sync_screens.dart';
import '../l10n/l10n.dart';
import '../widgets/placeholder_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Registration pattern for other agents:
/// - a tab screen: replace the placeholder builder of its branch below
///   (Plan → budget, Social → feed/friends/groups, Me stays MeScreen);
/// - a full-screen route: add a GoRoute to [_fullScreen] with a path from
///   [Routes] (add the constant there);
/// - a Settings item: replace its entry in [_settingsPlaceholders] with a GoRoute.
GoRoute _placeholder(String path, String Function(AppLocalizations) title) =>
    GoRoute(
      path: path,
      builder: (context, _) => PlaceholderScreen(title: title(context.l10n)),
    );

final List<RouteBase> _settingsPlaceholders = [
  GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
  GoRoute(path: Routes.myAccounts, builder: (_, _) => const MyAccountsScreen()),
  GoRoute(path: Routes.categories, builder: (_, _) => const CategoriesScreen()),
  _placeholder(Routes.notifications, (l) => l.settingsNotifications),
  GoRoute(path: Routes.sync, builder: (_, _) => const SyncStatusScreen()),
  GoRoute(path: Routes.syncIssues, builder: (_, _) => const SyncIssuesScreen()),
  _placeholder(Routes.updates, (l) => l.settingsUpdates),
  _placeholder(Routes.privacy, (l) => l.settingsPrivacy),
  _placeholder(Routes.insights, (l) => l.insights),
];

final List<RouteBase> _fullScreen = [
  GoRoute(path: Routes.signIn, builder: (_, _) => const AuthFlowScreen()),
  GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
  GoRoute(
    path: Routes.checkPayments,
    builder: (_, _) => const CheckPaymentsScreen(),
  ),
  GoRoute(path: Routes.addPayment, builder: (_, _) => const AddPaymentScreen()),
  GoRoute(
    path: '/payments/:id',
    builder: (_, s) => PaymentDetailScreen(paymentId: s.pathParameters['id']!),
  ),
  // The Share sheet (posts agent) replaces this placeholder.
  GoRoute(
    path: '/share/:paymentId',
    builder: (context, _) =>
        PlaceholderScreen(title: context.l10n.sharePaymentTitle),
  ),
  GoRoute(
    path: Routes.paymentApps,
    builder: (_, _) => const PaymentAppsScreen(),
  ),
  GoRoute(
    path: Routes.notificationLog,
    builder: (_, _) => const NotificationLogScreen(),
  ),
  GoRoute(
    path: Routes.troubleshooting,
    builder: (_, _) => const TroubleshootingScreen(),
  ),
  GoRoute(path: Routes.about, builder: (_, _) => const AboutScreen()),
  ..._settingsPlaceholders,
];

GoRouter buildRouter({String initialLocation = Routes.home}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.activity,
              builder: (_, s) => ActivityLink(
                query: s.uri.queryParameters,
                child: const ActivityScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.plan, builder: (_, _) => const PlanScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.social,
              builder: (_, _) => const SocialScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.me, builder: (_, _) => const MeScreen()),
          ],
        ),
      ],
    ),
    ..._fullScreen,
  ],
);

/// The app router. Tests override it with their own [buildRouter] call.
final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter();
  ref.onDispose(router.dispose);
  return router;
});
