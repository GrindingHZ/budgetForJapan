/// TR-NET-01: the build-time config of one environment, passed with
/// `--dart-define-from-file=env/<name>.json`. No URL is hard-coded anywhere else.
abstract final class Env {
  /// For example http://10.0.2.2:3000 (emulator) or `https://api.<domain>`.
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Clerk publishable key (not a secret).
  static const String clerkPublishableKey = String.fromEnvironment(
    'CLERK_PUBLISHABLE_KEY',
  );

  /// dev | staging | prod. Sent as X-App-Env (TR-NET-08).
  static const String envName = String.fromEnvironment(
    'ENV_NAME',
    defaultValue: 'dev',
  );

  /// The self-updater manifest (TR-UPD-01).
  static const String releasesManifestUrl = String.fromEnvironment(
    'RELEASES_MANIFEST_URL',
  );

  static bool get isProd => envName == 'prod';

  /// FCM is optional until a Firebase project exists: only builds with
  /// `--dart-define=FCM_ENABLED=true` (and a google-services.json) start it.
  static const bool fcmEnabled = bool.fromEnvironment('FCM_ENABLED');

  /// TR-NET-11: non-prod builds show a banner with ENV_NAME and the API host.
  static bool get showBanner => !isProd;

  /// "10.0.2.2:3000" for the banner and Settings → About.
  static String get apiHost {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || uri.host.isEmpty) return apiBaseUrl;
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }
}
