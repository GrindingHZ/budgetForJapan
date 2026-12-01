import '../../domain/entities/auth_session.dart';
import '../../domain/entities/me.dart';

/// Wire models of the users routes. Field names are those of the contract
/// schemas (MeDto, UpdateMeDto, UsernameAvailabilityDto, DevUsersDto), checked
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
  ];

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

/// GET /v1/dev/users → {items: [{username, displayName}]}.
class DevUsersDto {
  static const schema = 'DevUsersDto';
  static const itemSchema = 'DevUserDto';
  static const readFields = ['items'];
  static const itemFields = ['username', 'displayName'];

  static List<DevUser> parse(Map<String, Object?> json) => [
    for (final i in (json['items'] as List? ?? const []).cast<Map>())
      DevUser(
        username: i['username'] as String,
        displayName: (i['displayName'] as String?) ?? i['username'] as String,
      ),
  ];
}
