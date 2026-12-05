import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/auth/presentation/screens/account_screen.dart';
import '../../features/auth/presentation/screens/auth_flow_screen.dart';
import '../../features/budget/presentation/screens/plan_screen.dart';
import '../../features/capture/presentation/notification_log/notification_log_screen.dart';
import '../../features/capture/presentation/payment_apps/payment_apps_screen.dart';
import '../../features/categories/presentation/screens/categories_screen.dart';
import '../../features/check_payments/presentation/screens/check_payments_screen.dart';
import '../../features/feed/presentation/screens/feed_tab.dart';
import '../../features/feed/presentation/screens/archive_screen.dart';
import '../../features/feed/presentation/screens/post_detail_screen.dart';
import '../../features/friends/presentation/screens/add_friend_screen.dart';
import '../../features/friends/presentation/screens/blocks_screen.dart';
import '../../features/friends/presentation/screens/friends_tab.dart';
import '../../features/friends/presentation/screens/my_qr_screen.dart';
import '../../features/groups/presentation/screens/group_screen.dart';
import '../../features/groups/presentation/screens/groups_tab.dart';
import '../../features/groups/presentation/widgets/removed_notices_gate.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/insights/presentation/screens/insight_month_screen.dart';
import '../../features/insights/presentation/screens/insights_screen.dart';
import '../../features/leaderboard/presentation/widgets/leaderboard_section.dart';
import '../../features/notifications/presentation/screens/notification_settings_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/payments/presentation/screens/activity_link.dart';
import '../../features/payments/presentation/screens/activity_screen.dart';
import '../../features/payments/presentation/screens/add_payment_screen.dart';
import '../../features/payments/presentation/screens/payment_detail_screen.dart';
import '../../features/posts/presentation/screens/share_sheet_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/settings/presentation/screens/design_system_screen.dart';
import '../../features/settings/presentation/screens/developer_options_screen.dart';
import '../../features/settings/presentation/screens/me_screen.dart';
import '../../features/settings/presentation/screens/my_accounts_screen.dart';
import '../../features/settings/presentation/screens/privacy_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/troubleshooting_screen.dart';
import '../../features/social/presentation/social_screen.dart';
import '../../features/sync/presentation/screens/sync_screens.dart';
import '../../features/update/presentation/screens/update_screen.dart';
import 'app_shell.dart';
import 'deep_links.dart';
import 'routes.dart';
import 'session_scoped.dart';
import 'tab_reselect.dart';

/// Registration pattern for other agents:
/// - a tab screen: replace the placeholder builder of its branch below
///   (Plan → budget, Social → feed/friends/groups, Me stays MeScreen);
/// - a full-screen route: add a GoRoute to [_fullScreen] with a path from
///   [Routes] (add the constant there);
/// - a Settings item: replace its entry in [_settingsPlaceholders] with a GoRoute.
final List<RouteBase> _settingsPlaceholders = [
  GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
  GoRoute(path: Routes.myAccounts, builder: (_, _) => const MyAccountsScreen()),
  GoRoute(path: Routes.categories, builder: (_, _) => const CategoriesScreen()),
  GoRoute(
    path: Routes.notifications,
    builder: (_, _) => const NotificationSettingsScreen(),
  ),
  GoRoute(path: Routes.sync, builder: (_, _) => const SyncStatusScreen()),
  GoRoute(path: Routes.syncIssues, builder: (_, _) => const SyncIssuesScreen()),
  GoRoute(path: Routes.updates, builder: (_, _) => const UpdateScreen()),
  GoRoute(path: Routes.privacy, builder: (_, _) => const PrivacyScreen()),
  GoRoute(
    path: Routes.insights,
    builder: (_, _) => const InsightsScreen(),
    routes: [
      GoRoute(
        path: ':month',
        builder: (_, s) =>
            InsightMonthScreen(month: s.pathParameters['month']!),
      ),
    ],
  ),
];

/// The account flow. Leaving it before the end (close, back) ends the
/// half-done sign-in, so the next Sign in starts at the email.
GoRoute authFlowRoute() => GoRoute(
  path: Routes.signIn,
  builder: (_, _) => const AuthFlowScreen(),
  onExit: (context, _) {
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(sessionControllerProvider.notifier).abandonSignIn().ignore();
    return true;
  },
);

final List<RouteBase> _fullScreen = [
  authFlowRoute(),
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
  // The Share sheet (BR-PST-01..04).
  GoRoute(
    path: '/share/:paymentId',
    builder: (_, s) =>
        ShareSheetScreen(paymentId: s.pathParameters['paymentId']!),
  ),
  // Social (P5/P6): deep-link targets and their screens. `/friends`
  // (notification `friend_request_received`) is the Social tab with Friends open.
  GoRoute(
    path: Routes.friends,
    redirect: (_, s) => Routes.socialTab(
      s.uri.queryParameters['tab'] == 'requests' ? 'requests' : 'friends',
    ),
  ),
  GoRoute(
    path: Routes.friendsAdd,
    builder: (_, s) => AddFriendScreen(code: s.uri.queryParameters['code']),
  ),
  GoRoute(path: Routes.friendsQr, builder: (_, _) => const MyQrScreen()),
  GoRoute(path: Routes.friendsBlocks, builder: (_, _) => const BlocksScreen()),
  GoRoute(path: Routes.archive, builder: (_, _) => const ArchiveScreen()),
  GoRoute(
    path: '/posts/:id',
    builder: (_, s) => PostDetailScreen(postId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/groups/:id',
    builder: (_, s) => GroupScreen(
      groupId: s.pathParameters['id']!,
      leaderboard: (id) => LeaderboardSection(groupId: id),
    ),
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
  GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
  GoRoute(path: Routes.about, builder: (_, _) => const AboutScreen()),
  GoRoute(
    path: Routes.developerOptions,
    builder: (_, _) => const DeveloperOptionsScreen(),
  ),
  GoRoute(
    path: Routes.designSystem,
    builder: (_, _) => const DesignSystemScreen(),
  ),
  ..._settingsPlaceholders,
];

GoRouter buildRouter({String initialLocation = Routes.home}) => GoRouter(
  initialLocation: initialLocation,
  // bolui:// links (QR, shared links) → app routes (deep_links.dart).
  redirect: (_, state) => deepLinkLocation(state.uri),
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) =>
          RemovedNoticesGate(child: AppShell(shell: shell)),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.home,
              builder: (_, _) => const TabRoot(tab: 0, child: HomeScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.activity,
              builder: (_, s) => TabRoot(
                tab: 1,
                child: ActivityLink(
                  query: s.uri.queryParameters,
                  child: const ActivityScreen(),
                ),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.plan,
              builder: (_, _) => const TabRoot(tab: 2, child: PlanScreen()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.social,
              builder: (_, s) => TabRoot(
                tab: 3,
                child: SessionScoped(
                  child: SocialScreen(
                    tab: s.uri.queryParameters['tab'],
                    feed: const FeedTab(),
                    friends: const FriendsTab(),
                    groups: const GroupsTab(),
                  ),
                ),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.me,
              builder: (_, _) => const TabRoot(tab: 4, child: MeScreen()),
            ),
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
