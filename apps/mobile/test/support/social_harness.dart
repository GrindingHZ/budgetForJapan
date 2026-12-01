import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/core/router/app_router.dart';
import 'package:bolui/core/theme/app_theme.dart';

import 'harness.dart';

/// Pumps [child] at `/` under a small GoRouter: any other location shows
/// "route `<location>`", so a test sees where a tap went.
Future<GoRouter> pumpRouted(
  WidgetTester tester,
  TestApp app,
  Widget child, {
  List<Override> extra = const [],
}) async {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => child)],
    errorBuilder: (_, s) => Scaffold(body: Text('route ${s.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...app.overrides, ...extra],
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
  return router;
}

/// Pumps the app's real router at [location] with [extra] overrides.
Future<GoRouter> pumpAppRouter(
  WidgetTester tester,
  TestApp app, {
  required String location,
  List<Override> extra = const [],
}) async {
  final router = buildRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        routerProvider.overrideWithValue(router),
        ...extra,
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
  return router;
}
