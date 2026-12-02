import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/slots.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/features/home/presentation/screens/home_screen.dart';
import 'package:bolui/features/update/presentation/providers/update_providers.dart';
import 'package:bolui/features/update/presentation/screens/update_screen.dart';

import '../../support/harness.dart';
import 'update_fakes.dart';

const manifestUrl =
    'https://github.com/GrindingHZ/budgetForJapan/releases/latest/download/latest.json';

void main() {
  late FakeUpdateInstaller installer;
  late FakeHttp http;

  setUp(() {
    installer = FakeUpdateInstaller();
    http = FakeHttp((o) async => FakeAnswer.text(manifest()));
  });

  List<Override> overrides({String url = manifestUrl}) => [
    updateInstallerProvider.overrideWithValue(installer),
    updateHttpProvider.overrideWithValue(http.dio()),
    releasesManifestUrlProvider.overrideWithValue(url),
  ];

  appTest('TC-UPD-01 Check for updates offers a higher version with notes', (
    tester,
    app,
  ) async {
    await app.pump(tester, const UpdateScreen(), extra: overrides());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-available')), findsOneWidget);
    expect(find.text('BoLui 0.7.0 is ready to install.'), findsOneWidget);
    expect(find.text('Fixes'), findsOneWidget);
    expect(find.byKey(const Key('update-download')), findsOneWidget);
    expect(find.text('Installed: 0.1.0 (6)'), findsOneWidget);
  });

  appTest('nothing newer: up to date', (tester, app) async {
    http.answer = (_) async => FakeAnswer.text(manifest(versionCode: 6));
    await app.pump(tester, const UpdateScreen(), extra: overrides());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-up-to-date')), findsOneWidget);
  });

  appTest('without the install permission it explains the Android step', (
    tester,
    app,
  ) async {
    installer.allowed = false;
    await app.pump(tester, const UpdateScreen(), extra: overrides());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('update-download')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('update-failed-needsPermission')),
      findsOneWidget,
    );
    expect(installer.openedSettings, 1);
    // Try again goes back to the offered update.
    await tester.tap(find.byKey(const Key('update-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-download')), findsOneWidget);
  });

  appTest('a build without a manifest URL says so and sends nothing', (
    tester,
    app,
  ) async {
    await app.pump(tester, const UpdateScreen(), extra: overrides(url: ''));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-not-configured')), findsOneWidget);
    expect(http.requests, isEmpty);
  });

  appTest('TC-NET-04 after a 426 the screen says the server needs an update', (
    tester,
    app,
  ) async {
    await app.pump(tester, const UpdateScreen(), extra: overrides());
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UpdateScreen)),
    );
    container.read(upgradeRequiredProvider.notifier).set(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-required')), findsOneWidget);
  });

  appTest('TC-NET-04 the 426 banner opens Check for updates', (
    tester,
    app,
  ) async {
    await app.pumpRouter(tester, location: '/settings/sync');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container.read(upgradeRequiredProvider.notifier).set(true);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync-upgrade')));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateScreen), findsOneWidget);
  });

  appTest('TR-UPD-01 Home shows Update available once a day', (
    tester,
    app,
  ) async {
    await app.pump(
      tester,
      const HomeScreen(),
      extra: [...overrides(), homePlanCardSlotProvider.overrideWithValue(null)],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-update-banner')), findsOneWidget);
    expect(find.text('Update available: BoLui 0.7.0'), findsOneWidget);
    expect(http.requests, hasLength(1));
  });
}
