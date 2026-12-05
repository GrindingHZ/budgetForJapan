import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/di/ai_reading.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/l10n/l10n.dart';
import 'package:bolui/core/router/app_router.dart';
import 'package:bolui/core/theme/app_theme.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_capture_host.dart';
import 'fake_platform.dart';
import 'test_db.dart';

/// 30 Nov 2026 12:00 MYT.
final testNow = DateTime.utc(2026, 11, 30, 4);

/// Everything a widget or view-model test needs, with fakes for the platform.
class TestApp {
  TestApp({AppDatabase? db, DateTime? now})
    : db = db ?? memoryDb(),
      clock = FixedClock(now ?? testNow) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  }

  final AppDatabase db;
  final FixedClock clock;
  late final SharedPreferencesAsync prefs;
  final host = FakeCaptureHost();
  final listener = FakeListenerControl();
  final device = FakeDeviceControl();
  final ids = SequentialIdGenerator('id-');

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock),
    idGeneratorProvider.overrideWithValue(ids),
    prefsProvider.overrideWithValue(prefs),
    captureHostProvider.overrideWithValue(host),
    listenerControlProvider.overrideWithValue(listener),
    deviceControlProvider.overrideWithValue(device),
    // No template calls unless a test gives a fake (ADR 0025).
    captureTemplatesApiProvider.overrideWithValue(null),
  ];

  /// A container for view-model tests. Disposed at the end of the test.
  ProviderContainer container({List<Override> extra = const []}) {
    final c = ProviderContainer(
      overrides: [...overrides, ...extra],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Pumps [child] in a MaterialApp with the app theme and strings.
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides, ...extra],
        retry: (_, _) => null,
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      ),
    );
  }

  /// Pumps the real router at [location]. Returns the router.
  Future<GoRouter> pumpRouter(
    WidgetTester tester, {
    String location = '/home',
    List<Override> extra = const [],
  }) async {
    final router = buildRouter(initialLocation: location);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrides,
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

  Future<void> close() => db.close();
}

/// A widget test with a fresh [TestApp]. After [body] the widget tree is
/// removed and the zero-length timers drift starts on stream cancel run, so
/// no timer is pending at the end.
void appTest(
  String description,
  Future<void> Function(WidgetTester tester, TestApp app) body, {
  Size size = const Size(411, 1000),
}) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = TestApp();
    try {
      await body(tester, app);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 7));
      await app.close();
      await tester.pump();
    }
  });
}
