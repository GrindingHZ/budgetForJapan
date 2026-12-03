/// What other users see of a person (BR-PRV-04): display name, username and
/// profile photo. Shared by friends, groups, posts and the leaderboard.
class UserSummary {
  const UserSummary({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String username;
  final String displayName;

  /// The profile photo, a link valid for 60 minutes; null shows initials.
  /// Not part of equality: the same person gets a new link on every load.
  final String? avatarUrl;

  /// The display name, or the username when it is empty.
  String get name => displayName.trim().isEmpty ? username : displayName;

  @override
  bool operator ==(Object other) =>
      other is UserSummary &&
      other.id == id &&
      other.username == username &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, username, displayName);

  @override
  String toString() => 'UserSummary($username)';
}
