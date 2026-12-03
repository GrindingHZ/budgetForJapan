import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/core/router/app_router.dart';
import 'package:bolui/core/router/routes.dart';
import 'package:bolui/core/theme/app_theme.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/presentation/screens/account_screen.dart';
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
        authFlowRoute(),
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

  Future<void> signInWithEmail(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'mei@example.com',
    );
    await tester.pump(); // Continue turns on with a valid email.
    await tester.tap(find.byKey(const Key('sign-in-send-code')));
    await tester.pumpAndSettle();
    // The sixth digit submits the code.
    await tester.enterText(find.byKey(const Key('sign-in-code')), '424242');
    await tester.pumpAndSettle();
  }

  appTest('the sign-in screen offers only the email code', (tester, app) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-send-code')), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
    expect(find.byKey(const Key('clerk-missing')), findsNothing);
  });

  appTest('TC-AUTH-06 email sign-in → I agree → username once → back', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await signInWithEmail(tester);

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
    await tester.tap(find.byKey(const Key('account-sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-signed-out')), findsOneWidget);
    await tester.tap(find.byKey(const Key('account-sign-in')));
    await tester.pumpAndSettle();
    await signInWithEmail(tester);
    expect(find.byKey(const Key('profile-username')), findsNothing);
    expect(find.byKey(const Key('consent-agree')), findsNothing);
    expect(find.byKey(const Key('account-display-name')), findsOneWidget);
  });

  appTest('closing the setup half-way ends it; Sign in starts at the email', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await signInWithEmail(tester);
    await tester.tap(find.byKey(const Key('consent-agree')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-username')), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(gateway.signOuts, 1);

    await openSignIn(tester, router);
    expect(find.byKey(const Key('profile-username')), findsNothing);
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(hooks.events, isEmpty);
  });

  appTest('BR-PRV-01 "Not now" on the upload notice stays signed out', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await signInWithEmail(tester);
    await tester.tap(find.byKey(const Key('consent-decline')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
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
    await signInWithEmail(tester);
    expect(find.text("Remove this phone's data first?"), findsWidgets);
    expect(find.byKey(const Key('diff-account-remove')), findsOneWidget);
    // Neither choice is preselected: Continue waits for one.
    final next = find.descendant(
      of: find.byKey(const Key('diff-account-continue')),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    await tester.tap(find.byKey(const Key('diff-account-keep')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('diff-account-continue')));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(hooks.events, ['in']);
  });

  appTest('sign-in is explained when Clerk is not set up', (tester, app) async {
    gateway.configured = false;
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    expect(find.byKey(const Key('clerk-missing')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-email')), findsNothing);
  });

  appTest('email + one-time code sign-in', (tester, app) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'mei@example.com',
    );
    await tester.pump(); // Continue turns on with a valid email.
    await tester.tap(find.byKey(const Key('sign-in-send-code')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Enter the 6-digit code we sent to mei@example.com.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('sign-in-resend')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sign-in-code')), '424242');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consent-agree')), findsOneWidget);
  });

  appTest('Continue waits for an email; a wrong code shows under the boxes', (
    tester,
    app,
  ) async {
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    FilledButton cont() => tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(const Key('sign-in-send-code')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(cont().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('sign-in-email')), 'mei@ex');
    await tester.pump();
    expect(cont().onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('sign-in-email')),
      'mei@example.com',
    );
    await tester.pump();
    expect(cont().onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('sign-in-send-code')));
    await tester.pumpAndSettle();

    gateway.failWith = const AuthException(AuthError.codeInvalid);
    await tester.enterText(find.byKey(const Key('sign-in-code')), '111111');
    await tester.pumpAndSettle();
    expect(find.text('That code is wrong or has expired.'), findsOneWidget);
    expect(find.byKey(const Key('consent-agree')), findsNothing);

    await tester.tap(find.byKey(const Key('sign-in-go-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-code')), findsNothing);
  });

  appTest('BR-ACC-07 Remove is picked, then Continue removes', (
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
    await signInWithEmail(tester);
    await tester.tap(find.byKey(const Key('diff-account-remove')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('diff-account-continue')));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(await app.db.select(app.db.payments).get(), isEmpty);
  });

  appTest('BR-ACC-08 Delete account needs the typed username', (
    tester,
    app,
  ) async {
    repo.current = testMe(username: 'meiling', needsConsent: false);
    final router = await pumpFlow(tester, app);
    await openSignIn(tester, router);
    await signInWithEmail(tester);
    router.push(Routes.account);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-delete')));
    await tester.pumpAndSettle();
    final confirm = find.descendant(
      of: find.byKey(const Key('delete-confirm')),
      matching: find.byType(FilledButton),
    );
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
    await tester.tap(find.byTooltip('Discard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync-issue-discard-ok')));
    await tester.pumpAndSettle();
    expect(find.text('No sync issues.'), findsOneWidget);
  });
}
