import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/open_database.dart';
import 'core/di/providers.dart';
import 'core/di/repositories.dart';
import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/env_banner.dart';

/// UI entry point. The capture engine has its own entry point (capture_main.dart).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  // The native listener filters by its own copy of the chosen apps.
  try {
    await container.read(paymentAppsProvider).syncToNative();
    await container.read(listenerControlProvider).ensureActive();
  } catch (_) {}
  runApp(
    UncontrolledProviderScope(container: container, child: const SakuApp()),
  );
}

class SakuApp extends ConsumerWidget {
  const SakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => context.l10n.appTitle,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: ref.watch(routerProvider),
    builder: (context, child) => EnvBanner(child: child ?? const SizedBox()),
  );
}
