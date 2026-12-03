import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_main.dart' as capture;
import 'core/database/open_database.dart';
import 'core/di/notifications.dart';
import 'core/di/providers.dart';
import 'core/di/repositories.dart';
import 'core/di/session.dart';
import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/font_licenses.dart';
import 'core/router/push_once.dart';
import 'core/router/routes.dart';
import 'core/widgets/env_banner.dart';
import 'core/widgets/ui/bolui_mark.dart';
import 'core/widgets/server_notice_banner.dart';
import 'features/auth/presentation/providers/session_controller.dart';
import 'features/notifications/presentation/widgets/notification_tap_listener.dart';

/// The headless capture engine's entry point. Native `DartEntrypoint(path,
/// "captureMain")` looks only in the root library, so this forwards to the
/// real entry point in capture_main.dart (12.2).
@pragma('vm:entry-point')
Future<void> captureMain() => capture.captureMain();

/// UI entry point.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // The first frame matches the native splash while the database opens.
  runApp(const BoLuiLaunchScreen());
  final db = await openAppDatabase();
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  // The native listener filters by its own copy of the chosen apps.
  try {
    await container.read(paymentAppsProvider).syncToNative();
    await container.read(listenerControlProvider).ensureActive();
  } catch (_) {}
  // Restores the session; when signed in with consent, sync starts (P3).
  container.read(sessionControllerProvider);
  container.read(onlineFeaturesEnabledProvider);
  await deliverLaunchTap(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const BoLuiApp()),
  );
}

class BoLuiApp extends ConsumerWidget {
  const BoLuiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => context.l10n.appTitle,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: ThemeMode.system,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: ref.watch(routerProvider),
    builder: (context, child) => EnvBanner(
      child: ServerNoticeBanner(
        onUpdateTap: () => ref.read(routerProvider).pushOnce(Routes.updates),
        child: NotificationTapListener(
          onOpen: (location) => ref.read(routerProvider).pushOnce(location),
          child: child ?? const SizedBox(),
        ),
      ),
    ),
  );
}
