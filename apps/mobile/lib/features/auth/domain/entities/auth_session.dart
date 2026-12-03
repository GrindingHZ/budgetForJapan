/// How the user signed in. A stored value no longer listed here reads as
/// signed out.
enum AuthMethod {
  /// Clerk: email + one-time code.
  clerk;

  static AuthMethod? fromName(String? v) =>
      values.where((m) => m.name == v).firstOrNull;
}

/// The signed-in identity of the auth provider (not yet the BoLui profile).
class AuthSession {
  const AuthSession({
    required this.method,
    required this.subject,
    this.email,
    this.firstName,
  });

  final AuthMethod method;

  /// The Clerk user id.
  final String subject;
  final String? email;

  /// From the Clerk profile, for the default display name (BR-ACC-04).
  final String? firstName;

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.method == method &&
      other.subject == subject;

  @override
  int get hashCode => Object.hash(method, subject);
}
