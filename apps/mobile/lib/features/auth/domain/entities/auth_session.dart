/// How the user signed in (BR-ACC-02, TR-AUT-02).
enum AuthMethod {
  /// Clerk: Google or email + one-time code.
  clerk,

  /// Dev flavor only: "Sign in as a seeded user" (X-Dev-User).
  dev;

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

  /// The Clerk user id, or the dev username.
  final String subject;
  final String? email;

  /// From Google, for the default display name (BR-ACC-04).
  final String? firstName;

  @override
  bool operator ==(Object other) =>
      other is AuthSession &&
      other.method == method &&
      other.subject == subject;

  @override
  int get hashCode => Object.hash(method, subject);
}

/// A seeded user of a dev server (GET /v1/dev/users).
class DevUser {
  const DevUser({required this.username, required this.displayName});

  final String username;
  final String displayName;
}
