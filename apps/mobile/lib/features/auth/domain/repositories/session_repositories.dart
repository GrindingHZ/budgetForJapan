import '../entities/auth_session.dart';
import '../entities/me.dart';

/// What the session keeps between app runs (settings, not synced).
abstract interface class SessionStore {
  Future<AuthMethod?> method();
  Future<void> setMethod(AuthMethod? method);

  /// The last profile, so the app opens signed in while offline.
  Future<Me?> cachedMe();
  Future<void> setCachedMe(Me? me);

  /// The account the phone's data belongs to (kept after sign out, BR-ACC-07).
  Future<String?> lastAccountId();
  Future<void> setLastAccountId(String id);

  /// `auth_signed_in`: signed in with consent. The capture isolate reads it.
  Future<bool> signedIn();
  Future<void> setSignedIn(bool value);
}

/// What happens around a session (implemented by the sync feature).
abstract interface class SessionHooks {
  /// Signed in with consent: start sync.
  Future<void> onSignedIn();

  /// Leaving the session: stop sync.
  Future<void> onSignedOut();
}

/// No hooks (tests, or before the sync feature is wired).
class NoSessionHooks implements SessionHooks {
  const NoSessionHooks();

  @override
  Future<void> onSignedIn() async {}

  @override
  Future<void> onSignedOut() async {}
}
