import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/open_database.dart';
import 'core/platform/capture_host.dart';
import 'features/auth/data/repositories/prefs_session_store.dart';
import 'features/capture/data/services/capture_runner.dart';

/// The headless capture engine (12.3). Native CaptureEngine starts a
/// FlutterEngine at this entry point on the first notification; later
/// notifications ask it to read the queue again. No network, no UI (TR-CAP-02).
@pragma('vm:entry-point')
Future<void> captureMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final prefs = SharedPreferencesAsync();
    await runCapture(
      host: ChannelCaptureHost(),
      open: openAppDatabase,
      prefs: prefs,
      profileName: () async =>
          (await PrefsSessionStore(prefs).cachedMe())?.displayName,
    );
  } catch (e) {
    // The drain handler stays; the next native wake tries again.
    debugPrint('BoLui capture: start failed (${e.runtimeType})');
  }
}
