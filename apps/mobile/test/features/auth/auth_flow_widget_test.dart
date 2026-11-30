import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:go_router/go_router.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/core/router/routes.dart';
import 'package:bolui/core/theme/app_theme.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/presentation/screens/account_screen.dart';
import 'package:bolui/features/auth/presentation/screens/auth_flow_screen.dart';
import 'package:bolui/features/sync/presentation/screens/sync_screens.dart';

import '../../support/fake_auth.dart';
import '../../support/harness.dart';
import '../../support/sync_phone.dart';

void main() {
  late FakeAuthGateway gateway;
  late FakeAccountRepository repo;
  late RecordingHooks hooks;

  setUp(() {
    gateway = FakeAuthGateway();
    repo = FakeAccountRepository(testMe());
    hooks = RecordingHooks();
  });

  /// '/' and the account routes, with the fakes.
  Future<GoRouter> pumpFlow(WidgetTester tester, TestApp app) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('start')),
        GoRoute(path: Routes.me, builder: (_, _) => const Text('me')),
        GoRoute(path: Routes.signIn, builder: (_, _) => const AuthFlowScreen()),
        GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
        GoRoute(path: Routes.sync, builder: (_, _) => const SyncStatusScreen()),
        GoRoute(
          path: Routes.syncIssues,
          builder: (_, _) => const SyncIssuesScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          authGatewayProvider.overrideWithValue(gateway),
          accountRepositoryProvider.overrideWithValue(repo),
          sessionHooksProvider.overrideWithValue(hooks),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> openSignIn(WidgetTester tester, GoRouter router) async {
    router.push(Routes.signIn);
    await tester.pumpAndSettle();
  }

  appTest('a Clerk-mode server (dev route 404) hides the seeded-user section', (
    tester,
    app,
  ) async {
    gateway.devUsersError = const ApiFailure('NOT_FOUND', statusCode: 404);
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.text('Sign in as a seeded user'), findsNothing);
    expect(find.text('Something went wrong. Try again.'), findsNothing);
  });

  appTest('another dev-list error still shows the section with the error', (
    tester,
    app,
  ) async {
    gateway.devUsersError = const ApiFailure('INTERNAL', statusCode: 500);
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.text('Sign in as a seeded user'), findsOneWidget);
  });

  appTest('TC-AUTH-06 dev sign-in → I agree → username once → back', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.text('Sign in as a seeded user'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dev-user-meiling')));
    await tester.pumpAndSettle();

    // BR-PRV-01: the upload notice before any sync.
    expect(find.text('What BoLui uploads'), findsWidgets);
    expect(hooks.events, isEmpty);
    await tester.tap(find.byKey(const Key('consent-agree')));
    await tester.pumpAndSettle();

    // BR-ACC-03: the username step with a live check.
    expect(find.byKey(const Key('profile-username')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-username')), 'arif');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('That username is taken.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('profile-username')),
      'meiling',
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Available'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-continue')));
    await tester.pumpAndSettle();

    expect(find.text('start'), findsOneWidget);
    expect(hooks.events, ['in']);
    expect(await app.prefs.getBool(SessionKeys.signedIn), isTrue);

    // Sign out, sign in again: no consent and no username step this time.
    router.push(Routes.account);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-signed-out')), findsOneWidget);
    await tester.tap(find.byKey(const Key('account-sign-in')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dev-user-meiling')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-username')), findsNothing);
    expect(find.byKey(const Key('consent-agree')), findsNothing);
    expect(find.byKey(const Key('account-display-name')), findsOneWidget);
  });

  appTest('BR-PRV-01 "Not now" on the upload notice stays signed out', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await tester.tap(find.byKey(const Key('dev-user-meiling')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('consent-decline')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dev-user-meiling')), findsOneWidget);
    expect(hooks.events, isEmpty);
    expect(gateway.signOuts, 1);
    expect(await app.prefs.getBool(SessionKeys.signedIn), isNot(true));
  });

  appTest('BR-ACC-07 another account asks "Remove this phone\'s data first?"', (
    tester,
    app,
  ) async {
    await OutboxWriter(app.db, app.clock).savePayment(
      paymentRow('p1', now: app.clock.now().millisecondsSinceEpoch),
    );
    await app.prefs.setString(SessionKeys.lastAccountId, 'someone-else');
    repo.current = testMe(username: 'meiling', needsConsent: false);
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await tester.tap(find.byKey(const Key('dev-user-meiling')));
    await tester.pumpAndSettle();
    expect(find.text("Remove this phone's data first?"), findsWidgets);
    expect(find.byKey(const Key('diff-account-remove')), findsOneWidget);
    await tester.tap(find.byKey(const Key('diff-account-keep')));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(hooks.events, ['in']);
  });

  appTest('Google and email are explained when Clerk is not set up', (
    tester,
    app,
  ) async {
    gateway.options = {};
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.byKey(const Key('clerk-missing')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-google')), findsNothing);
  });

  appTest('email + one-time code sign-in', (tester, app) async {
    gateway.options = {SignInOption.emailCode};
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'mei@example.com',
    );
    await tester.tap(find.byKey(const Key('sign-in-send-code')));
    await tester.pumpAndSettle();
    expect(find.text('We sent a code to mei@example.com.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sign-in-code')), '424242');
    await tester.tap(find.byKey(const Key('sign-in-verify')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consent-agree')), findsOneWidget);
  });

  appTest('BR-ACC-08 Delete account needs the typed username', (
    tester,
    app,
  ) async {
    repo.current = testMe(username: 'meiling', needsConsent: false);
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await tester.tap(find.byKey(const Key('dev-user-meiling')));
    await tester.pumpAndSettle();
    router.push(Routes.account);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-delete')));
    await tester.pumpAndSettle();
    final confirm = find.byKey(const Key('delete-confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('delete-username')), 'meiling');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.deletes, 1);
    expect(find.byKey(const Key('account-signed-out')), findsOneWidget);
  });

  appTest('Sync status shows pending; Sync issues lists rejected changes', (
    tester,
    app,
  ) async {
    await OutboxWriter(app.db, app.clock).savePayment(
      paymentRow('p1', now: app.clock.now().millisecondsSinceEpoch),
    );
    await OutboxWriter(app.db, app.clock).savePayment(
      paymentRow('p2', now: app.clock.now().millisecondsSinceEpoch),
    );
    await (app.db.update(
      app.db.syncOutbox,
    )..where((o) => o.entityId.equals('p2'))).write(
      const SyncOutboxCompanion(lastError: Value('VALIDATION_FAILED\nbad')),
    );
    final router = await pumpFlow(tester, app);
    router.push(Routes.sync);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sync-signed-out')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('sync-pending'))).data,
      '1',
    );
    await tester.tap(find.byKey(const Key('sync-issues')));
    await tester.pumpAndSettle();
    expect(
      find.text('The server did not accept this change.\nbad'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync-issue-discard-ok')));
    await tester.pumpAndSettle();
    expect(find.text('No sync issues.'), findsOneWidget);
  });
}
