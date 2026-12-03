/// The BoLui profile of the signed-in user (GET /v1/me).
class Me {
  const Me({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.usernameChangeAllowedAt,
    required this.consentVersion,
    required this.currentConsentVersion,
    required this.needsUsername,
    required this.needsConsent,
    required this.friendCode,
    required this.deleting,
    this.avatarUrl,
  });

  final String id;
  final String? username;
  final String displayName;
  final String? email;

  /// BR-ACC-05: the earliest time the username can change again; null = now.
  final DateTime? usernameChangeAllowedAt;
  final String? consentVersion;
  final String currentConsentVersion;
  final bool needsUsername;
  final bool needsConsent;
  final String friendCode;

  /// The account is being deleted (BR-ACC-08).
  final bool deleting;

  /// The profile photo, a link valid for 60 minutes; null shows initials.
  final String? avatarUrl;

  Me copyWith({
    String? username,
    String? displayName,
    DateTime? usernameChangeAllowedAt,
    String? consentVersion,
    bool? needsUsername,
    bool? needsConsent,
  }) => Me(
    id: id,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
    email: email,
    usernameChangeAllowedAt:
        usernameChangeAllowedAt ?? this.usernameChangeAllowedAt,
    consentVersion: consentVersion ?? this.consentVersion,
    currentConsentVersion: currentConsentVersion,
    needsUsername: needsUsername ?? this.needsUsername,
    needsConsent: needsConsent ?? this.needsConsent,
    friendCode: friendCode,
    deleting: deleting,
    avatarUrl: avatarUrl,
  );
}

/// The answer of the live username check (BR-ACC-03).
enum UsernameAvailability { available, taken, invalid }
