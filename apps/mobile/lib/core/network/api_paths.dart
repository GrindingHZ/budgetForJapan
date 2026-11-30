import 'social_endpoints.dart';

/// One API operation the app calls: the method and the path template of
/// packages/api-contract/openapi.json (ADR 0004). The contract test checks
/// every entry of [ApiEndpoints.all] against the committed contract.
class ApiEndpoint {
  const ApiEndpoint(this.method, this.template);

  final String method;

  /// For example `/v1/devices/{deviceId}`.
  final String template;

  /// The path with its `{name}` parts filled in (each value URL-encoded).
  String path([Map<String, String> params = const {}]) =>
      template.replaceAllMapped(
        RegExp(r'\{(\w+)\}'),
        (m) => Uri.encodeComponent(
          params[m.group(1)!] ??
              (throw ArgumentError('Missing path parameter ${m.group(1)}')),
        ),
      );

  @override
  String toString() => '$method $template';
}

/// The operations of core/network, auth and sync. Other features list theirs
/// next to their datasource and add them to [all].
abstract final class ApiEndpoints {
  static const health = ApiEndpoint('GET', '/health');

  // Users (spec 13.4).
  static const getMe = ApiEndpoint('GET', '/v1/me');
  static const updateMe = ApiEndpoint('PATCH', '/v1/me');
  static const deleteMe = ApiEndpoint('DELETE', '/v1/me');
  static const usernameAvailable = ApiEndpoint(
    'GET',
    '/v1/users/username-available',
  );

  // Devices (TR-PSH-10).
  static const putDevice = ApiEndpoint('PUT', '/v1/devices/{deviceId}');
  static const deleteDevice = ApiEndpoint('DELETE', '/v1/devices/{deviceId}');

  // Sync (12.6, 13.6).
  static const syncPush = ApiEndpoint('POST', '/v1/sync/push');
  static const syncPull = ApiEndpoint('GET', '/v1/sync/pull');

  // Dev only (TR-AUT-02).
  static const devUsers = ApiEndpoint('GET', '/v1/dev/users');

  // Suggestions (TR-SUG-03), used by features/suggestions.
  static const suggestionsLookup = ApiEndpoint(
    'POST',
    '/v1/suggestions/lookup',
  );

  // Insights (spec 9), used by features/insights.
  static const listInsights = ApiEndpoint('GET', '/v1/insights');
  static const getInsight = ApiEndpoint('GET', '/v1/insights/{month}');

  /// Dev only: reached behind `Env.isDevBuild` (lib/dev/).
  static const devGenerateInsight = ApiEndpoint(
    'POST',
    '/v1/dev/insights/{month}/generate',
  );

  // Push toggles (BR-PSH-01), used by features/notifications.
  static const getNotificationSettings = ApiEndpoint(
    'GET',
    '/v1/me/notification-settings',
  );
  static const updateNotificationSettings = ApiEndpoint(
    'PATCH',
    '/v1/me/notification-settings',
  );

  static const all = <ApiEndpoint>[
    health,
    getMe,
    updateMe,
    deleteMe,
    usernameAvailable,
    putDevice,
    deleteDevice,
    syncPush,
    syncPull,
    devUsers,
    suggestionsLookup,
    // Friends, groups, leaderboard, posts and feed (social_endpoints.dart).
    ...SocialEndpoints.all,
    listInsights,
    getInsight,
    devGenerateInsight,
    getNotificationSettings,
    updateNotificationSettings,
  ];
}
