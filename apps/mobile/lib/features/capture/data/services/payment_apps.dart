import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/platform/capture_host.dart';

/// The payment apps the user chose (BR-CAP-01). Settings hold them; the native
/// listener keeps a copy, so it can filter when the app is closed. (Koban)
class PaymentApps {
  PaymentApps(this._prefs, this._host);

  static const allowlistKey = 'payment_app_allowlist';
  static const chosenKey = 'payment_apps_chosen';

  final SharedPreferencesAsync _prefs;
  final CaptureHost? _host;

  /// The chosen apps. Empty when no key exists: the app reads nothing.
  Future<Set<String>> load() async =>
      (await _prefs.getStringList(allowlistKey))?.toSet() ?? <String>{};

  /// True after the user saved a choice once.
  Future<bool> chosen() async => await _prefs.getBool(chosenKey) ?? false;

  /// Write the apps to settings, then send them to the native listener.
  Future<void> save(Set<String> apps) async {
    await _prefs.setStringList(allowlistKey, apps.toList()..sort());
    await _prefs.setBool(chosenKey, true);
    await _host?.setPaymentApps(apps);
  }

  /// Send the saved apps to the native listener.
  Future<void> syncToNative() async => _host?.setPaymentApps(await load());
}

/// The signed-in flag the capture isolate reads (12.3 lookup queue). The auth
/// feature sets it; for now a plain setting.
abstract final class SessionFlags {
  static const signedInKey = 'auth_signed_in';

  static Future<bool> isSignedIn(SharedPreferencesAsync prefs) async =>
      await prefs.getBool(signedInKey) ?? false;
}
