import '../../features/friends/domain/entities/user_summary.dart';

/// Shared JSON readers of the social DTOs (schema UserSummaryDto, list pages).
abstract final class SocialJson {
  static const userSummarySchema = 'UserSummaryDto';
  static const userSummaryFields = [
    'id',
    'username',
    'displayName',
    'avatarUrl',
  ];

  static UserSummary user(Object? json) {
    final m = (json! as Map).cast<String, Object?>();
    return UserSummary(
      id: m['id']! as String,
      username: (m['username'] as String?) ?? '',
      displayName: (m['displayName'] as String?) ?? '',
      avatarUrl: m['avatarUrl'] as String?,
    );
  }

  static DateTime time(Object? v) =>
      v is String ? DateTime.parse(v).toUtc() : DateTime.utc(1970);

  static DateTime? timeOrNull(Object? v) =>
      v is String ? DateTime.parse(v).toUtc() : null;

  /// `{items, nextCursor}` (13.3 lists).
  static List<Map<String, Object?>> items(Map<String, Object?> page) => [
    for (final i in (page['items'] as List?) ?? const [])
      (i as Map).cast<String, Object?>(),
  ];

  static String? nextCursor(Map<String, Object?> page) =>
      page['nextCursor'] as String?;
}
