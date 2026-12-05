import 'social_endpoints.dart';

/// One API operation the app calls: the method and the path template of
/// packages/api-contract/openapi.json (ADR 0004). The contract test checks
/// every entry of [ApiEndpoints.all] against the committed contract.
class ApiEndpoint {
  const ApiEndpoint(this.method, this.template);

  final String method;

  /// For example `/v1/posts/{id}`.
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

  /// Developer options → Delete all data: everything but the account goes.
  static const resetMyData = ApiEndpoint('POST', '/v1/me/reset');
  static const usernameAvailable = ApiEndpoint(
    'GET',
    '/v1/users/username-available',
  );

  // Profile photo: a pre-signed upload, then save or remove it.
  static const avatarUpload = ApiEndpoint('POST', '/v1/media/avatar');
  static const setAvatar = ApiEndpoint('PUT', '/v1/me/avatar');
  static const removeAvatar = ApiEndpoint('DELETE', '/v1/me/avatar');

  // Sync (12.6, 13.6).
  static const syncPush = ApiEndpoint('POST', '/v1/sync/push');
  static const syncPull = ApiEndpoint('GET', '/v1/sync/pull');

  // Suggestions (TR-SUG-03), used by features/suggestions.
  static const suggestionsLookup = ApiEndpoint(
    'POST',
    '/v1/suggestions/lookup',
  );

  // AI reading of captured notifications (BR-AIX), used by features/capture.
  static const captureExtract = ApiEndpoint('POST', '/v1/capture/extract');

  // Learned notification templates (ADR 0025), used by features/capture.
  static const captureTemplates = ApiEndpoint('GET', '/v1/capture/templates');
  static const captureFeedback = ApiEndpoint('POST', '/v1/capture/feedback');

  // Insights (spec 9), used by features/insights.
  static const listInsights = ApiEndpoint('GET', '/v1/insights');
  static const getInsight = ApiEndpoint('GET', '/v1/insights/{month}');
  static const generateInsight = ApiEndpoint(
    'POST',
    '/v1/insights/{month}/generate',
  );

  // Notifications (BR-PSH-01), used by features/notifications.
  static const listNotifications = ApiEndpoint('GET', '/v1/me/notifications');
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
    resetMyData,
    usernameAvailable,
    avatarUpload,
    setAvatar,
    removeAvatar,
    syncPush,
    syncPull,
    suggestionsLookup,
    captureExtract,
    captureTemplates,
    captureFeedback,
    // Friends, groups, leaderboard, posts and feed (social_endpoints.dart).
    ...SocialEndpoints.all,
    listInsights,
    getInsight,
    generateInsight,
    listNotifications,
    getNotificationSettings,
    updateNotificationSettings,
  ];
}
