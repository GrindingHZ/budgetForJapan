import '../../../posts/domain/entities/post.dart';
import '../../domain/entities/me.dart';

/// Wire models of the users routes. Field names are those of the contract
/// schemas (MeDto, UpdateMeDto, UsernameAvailabilityDto), checked
/// by test/core/network/contract_test.dart.
class MeDto {
  const MeDto(this.json);

  final Map<String, Object?> json;

  static const schema = 'MeDto';

  factory MeDto.fromJson(Map<String, Object?> json) => MeDto(json);

  static DateTime? _time(Object? v) =>
      v is String ? DateTime.parse(v).toUtc() : null;

  Me toEntity() => Me(
    id: json['id']! as String,
    username: json['username'] as String?,
    displayName: (json['displayName'] as String?) ?? '',
    email: json['email'] as String?,
    usernameChangeAllowedAt: _time(json['usernameChangeAllowedAt']),
    consentVersion: json['consentVersion'] as String?,
    currentConsentVersion: (json['currentConsentVersion'] as String?) ?? '1',
    needsUsername: (json['needsUsername'] as bool?) ?? false,
    needsConsent: (json['needsConsent'] as bool?) ?? false,
    friendCode: (json['friendCode'] as String?) ?? '',
    deleting: json['status'] == 'deleting',
    avatarUrl: json['avatarUrl'] as String?,
  );

  /// The fields the app reads.
  static const readFields = [
    'id',
    'username',
    'displayName',
    'email',
    'usernameChangeAllowedAt',
    'consentVersion',
    'currentConsentVersion',
    'needsUsername',
    'needsConsent',
    'friendCode',
    'status',
    'avatarUrl',
  ];

  /// PUT /v1/me/avatar body (schema SetAvatarDto).
  static const setAvatarSchema = 'SetAvatarDto';
  static Map<String, Object?> setAvatar(String photoKey) => {
    'photoKey': photoKey,
  };

  /// POST /v1/media/avatar body and answer (the post photo upload schemas).
  static const avatarUploadRequestSchema = 'CreatePostPhotoUploadDto';
  static const avatarUploadSchema = 'PostPhotoUploadDto';
  static const avatarUploadFields = ['key', 'url', 'headers', 'expiresAt'];

  static Map<String, Object?> avatarUploadRequest(
    String contentType,
    int size,
  ) => {'contentType': contentType, 'sizeBytes': size};

  static PhotoUploadTicket avatarTicket(Map<String, Object?> j) =>
      PhotoUploadTicket(
        key: j['key']! as String,
        url: j['url']! as String,
        headers: {
          for (final e in ((j['headers'] as Map?) ?? const {}).entries)
            '${e.key}': '${e.value}',
        },
        expiresAt: _time(j['expiresAt']) ?? DateTime.utc(1970),
      );

  /// For the offline cache of the last profile.
  static Map<String, Object?> fromEntity(Me me) => {
    'id': me.id,
    'username': me.username,
    'displayName': me.displayName,
    'email': me.email,
    'usernameChangeAllowedAt': me.usernameChangeAllowedAt?.toIso8601String(),
    'consentVersion': me.consentVersion,
    'currentConsentVersion': me.currentConsentVersion,
    'needsUsername': me.needsUsername,
    'needsConsent': me.needsConsent,
    'friendCode': me.friendCode,
    'status': me.deleting ? 'deleting' : 'active',
    'avatarUrl': me.avatarUrl,
  };
}

/// PATCH /v1/me body. Absent fields stay as they are.
class UpdateMeDto {
  const UpdateMeDto({this.username, this.displayName, this.consentVersion});

  static const schema = 'UpdateMeDto';

  final String? username;
  final String? displayName;
  final String? consentVersion;

  Map<String, Object?> toJson() => {
    'username': ?username,
    'displayName': ?displayName,
    'consentVersion': ?consentVersion,
  };
}

/// GET /v1/users/username-available → {username, available, reason}.
class UsernameAvailabilityDto {
  static const schema = 'UsernameAvailabilityDto';
  static const readFields = ['username', 'available', 'reason'];

  static UsernameAvailability parse(Map<String, Object?> json) {
    if (json['available'] == true) return UsernameAvailability.available;
    return json['reason'] == 'invalid'
        ? UsernameAvailability.invalid
        : UsernameAvailability.taken;
  }
}
