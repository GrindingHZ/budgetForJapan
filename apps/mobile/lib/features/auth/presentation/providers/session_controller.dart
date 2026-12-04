import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../posts/domain/entities/post.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/me.dart';
import '../../domain/repositories/auth_gateway.dart';
import '../../domain/rules/account_rules.dart';

/// Where the user is in the account flow.
enum SessionStage {
  loading,

  /// BR-ACC-01: the app works without an account; online features are off.
  signedOut,

  /// BR-ACC-07: the phone's data belongs to another account.
  differentAccount,

  /// BR-PRV-01: the upload notice needs an explicit I agree.
  consent,

  /// BR-ACC-03/04: pick a username and display name (first sign-in only).
  profile,

  /// Signed in with consent: sync and online features run.
  signedIn,
}

class SessionState {
  const SessionState(this.stage, {this.auth, this.me, this.expired = false});

  static const loading = SessionState(SessionStage.loading);

  final SessionStage stage;
  final AuthSession? auth;
  final Me? me;

  /// Signed out by a second 401 (TR-AUT-01): "Sign in again".
  final bool expired;

  /// Online features (sync, friends, groups, AI) may run.
  bool get isOnline => stage == SessionStage.signedIn;
}

/// The account flow: sign in → (different account?) → consent → username
/// and display name → signed in; sign out, session expiry and delete.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    Future.microtask(_restore);
    return SessionState.loading;
  }

  AuthGateway get _gateway => ref.read(authGatewayProvider);

  /// The container may be gone after an await (tests, a provider that read
  /// the controller early): then nothing is written.
  void _set(SessionState s) {
    if (ref.mounted) state = s;
  }

  Future<void> _restore() async {
    if (!ref.mounted) return;
    final store = ref.read(sessionStoreProvider);
    AuthSession? s;
    try {
      s = await _gateway.restore();
    } catch (_) {
      s = null;
    }
    if (!ref.mounted) return;
    if (s == null) {
      if (await store.signedIn()) await store.setSignedIn(false);
      _set(const SessionState(SessionStage.signedOut));
      return;
    }
    final cached = await store.cachedMe();
    final signedIn = await store.signedIn();
    if (!ref.mounted) return;
    if (signedIn && cached != null && !cached.needsConsent) {
      // Opens signed in, also offline; the profile is read again below.
      await _complete(s, cached);
      unawaited(_refreshMe());
      return;
    }
    try {
      await _afterProviderSignIn(s);
    } catch (_) {
      if (!ref.mounted) return;
      _set(const SessionState(SessionStage.signedOut));
    }
  }

  Future<void> _refreshMe() async {
    try {
      final me = await ref.read(accountRepositoryProvider).me();
      if (!ref.mounted || state.stage != SessionStage.signedIn) return;
      if (me.needsConsent) {
        // A new consent version: sync stops until the user agrees again.
        await ref.read(sessionHooksProvider).onSignedOut();
        await ref.read(sessionStoreProvider).setSignedIn(false);
        _set(SessionState(SessionStage.consent, auth: state.auth, me: me));
        return;
      }
      await ref.read(sessionStoreProvider).setCachedMe(me);
      _set(SessionState(SessionStage.signedIn, auth: state.auth, me: me));
    } catch (_) {
      // Offline: keep the cached profile.
    }
  }

  /// After the provider signed in: read the profile, then the next step.
  Future<void> _afterProviderSignIn(AuthSession s) async {
    final Me me;
    try {
      me = await ref.read(accountRepositoryProvider).me();
    } catch (_) {
      if (ref.mounted) await _gateway.signOut();
      rethrow;
    }
    if (!ref.mounted) return;
    final store = ref.read(sessionStoreProvider);
    final local = ref.read(localAccountDataProvider);
    final lastAccountId = await store.lastAccountId();
    if (AccountRules.asksDifferentAccount(
      lastAccountId: lastAccountId,
      newAccountId: me.id,
      phoneHasData: await local.hasData(),
    )) {
      _set(SessionState(SessionStage.differentAccount, auth: s, me: me));
      return;
    }
    if (lastAccountId != null && lastAccountId != me.id) {
      // Nothing to ask about, but the pull cursor and the other per-account
      // state belong to the previous account: start from scratch.
      await local.removeAll();
      await store.setLastAccountId(me.id);
      if (!ref.mounted) return;
    }
    await _advance(s, me);
  }

  Future<void> _advance(AuthSession s, Me me) async {
    if (me.needsConsent) {
      _set(SessionState(SessionStage.consent, auth: s, me: me));
    } else if (me.needsUsername) {
      _set(SessionState(SessionStage.profile, auth: s, me: me));
    } else {
      await _complete(s, me);
    }
  }

  Future<void> _complete(AuthSession s, Me me) async {
    final store = ref.read(sessionStoreProvider);
    await store.setLastAccountId(me.id);
    await store.setCachedMe(me);
    await store.setSignedIn(true);
    if (!ref.mounted) return;
    _set(SessionState(SessionStage.signedIn, auth: s, me: me));
    try {
      await ref.read(sessionHooksProvider).onSignedIn();
    } catch (_) {
      // Sync starts again on the next trigger.
    }
  }

  ({AuthSession auth, Me me}) _pending() {
    final a = state.auth, m = state.me;
    if (a == null || m == null) {
      throw const AuthFailure('no sign-in in progress');
    }
    return (auth: a, me: m);
  }

  // ---------------------------------------------------------- sign in

  Future<void> sendEmailCode(String email) => _gateway.sendEmailCode(email);

  Future<void> verifyEmailCode(String code) async =>
      _afterProviderSignIn(await _gateway.verifyEmailCode(code));

  // ------------------------------------------------- BR-ACC-07 prompt

  /// "Remove": the phone's data goes, the account's data comes down.
  Future<void> removePhoneData() async {
    final p = _pending();
    await ref.read(localAccountDataProvider).removeAll();
    await ref.read(sessionStoreProvider).setLastAccountId(p.me.id);
    await _advance(p.auth, p.me);
  }

  /// "Keep and merge": the phone's data is uploaded to this account.
  Future<void> keepAndMerge() async {
    final p = _pending();
    await ref.read(localAccountDataProvider).prepareMergeIntoNewAccount();
    await ref.read(sessionStoreProvider).setLastAccountId(p.me.id);
    await _advance(p.auth, p.me);
  }

  // ------------------------------------------------------ BR-PRV-01

  Future<void> agreeToUpload() async {
    final p = _pending();
    final me = await ref
        .read(accountRepositoryProvider)
        .update(consentVersion: p.me.currentConsentVersion);
    await _advance(p.auth, me);
  }

  /// Without consent the user stays signed out.
  Future<void> declineUpload() async {
    await _gateway.signOut();
    _set(const SessionState(SessionStage.signedOut));
  }

  /// The account flow was closed before it finished (the different-account
  /// prompt, the upload notice or the username step): the provider session
  /// ends too, so the next Sign in starts at the email, with any email.
  Future<void> abandonSignIn() async {
    if (!_midFlow.contains(state.stage)) return;
    try {
      await _gateway.signOut();
    } catch (_) {}
    if (!_midFlow.contains(state.stage)) return;
    _set(const SessionState(SessionStage.signedOut));
  }

  static const _midFlow = {
    SessionStage.differentAccount,
    SessionStage.consent,
    SessionStage.profile,
  };

  // -------------------------------------------------- BR-ACC-03/04

  Future<UsernameAvailability> checkUsername(String username) async {
    if (!AccountRules.isValidUsername(username)) {
      return UsernameAvailability.invalid;
    }
    return ref
        .read(accountRepositoryProvider)
        .usernameAvailable(AccountRules.normalizeUsername(username));
  }

  Future<void> submitProfile({
    required String username,
    required String displayName,
  }) async {
    final p = _pending();
    final me = await ref
        .read(accountRepositoryProvider)
        .update(
          username: AccountRules.normalizeUsername(username),
          displayName: displayName.trim(),
        );
    await _advance(p.auth, me.copyWith(needsUsername: false));
  }

  /// The default display name of the profile step (BR-ACC-04).
  String defaultDisplayName() {
    final me = state.me;
    final auth = state.auth;
    final fromProvider = AccountRules.defaultDisplayName(
      firstName: auth?.firstName,
      email: auth?.email ?? me?.email,
    );
    if (fromProvider.isNotEmpty) return fromProvider;
    return me?.displayName ?? '';
  }

  // ----------------------------------------- Settings → Account

  Future<void> _updateMe(Future<Me> Function() call) async {
    final me = await call();
    await ref.read(sessionStoreProvider).setCachedMe(me);
    _set(SessionState(state.stage, auth: state.auth, me: me));
  }

  /// The profile the server sent after a change made elsewhere (Developer
  /// options → Delete all data drops the photo).
  Future<void> useProfile(Me me) => _updateMe(() async => me);

  /// BR-ACC-04.
  Future<void> changeDisplayName(String name) => _updateMe(
    () => ref.read(accountRepositoryProvider).update(displayName: name.trim()),
  );

  /// Uploads [photo] (a prepared square) and makes it my profile photo.
  Future<void> changeProfilePhoto(PreparedPhoto photo) =>
      _updateMe(() => ref.read(changeProfilePhotoProvider)(photo));

  /// Back to initials.
  Future<void> removeProfilePhoto() =>
      _updateMe(() => ref.read(accountRepositoryProvider).removeAvatar());

  /// BR-ACC-05: at most once every 30 days (the server checks too).
  Future<void> changeUsername(String username) async {
    final me = state.me;
    if (me != null &&
        !AccountRules.canChangeUsername(me, ref.read(clockProvider).now())) {
      throw const ValidationFailure('USERNAME_CHANGE_TOO_SOON');
    }
    await _updateMe(
      () => ref
          .read(accountRepositoryProvider)
          .update(username: AccountRules.normalizeUsername(username)),
    );
  }

  /// BR-ACC-07: local data stays; sync stops.
  Future<void> signOut() => _leave();

  /// TR-AUT-01: a second 401 signs the user out of online features.
  Future<void> onUnauthorized() async {
    if (state.stage == SessionStage.signedOut ||
        state.stage == SessionStage.loading) {
      return;
    }
    await _leave(expired: true);
  }

  /// BR-ACC-08: confirmed by typing the username. Phone data stays.
  Future<void> deleteAccount(String typedUsername) async {
    final me = state.me;
    if (me == null || !AccountRules.deleteConfirmed(me, typedUsername)) {
      throw const ValidationFailure('username does not match');
    }
    await ref.read(accountRepositoryProvider).deleteAccount();
    await _leave();
  }

  Future<void> _leave({bool expired = false}) async {
    try {
      await ref.read(sessionHooksProvider).onSignedOut();
    } catch (_) {}
    try {
      await _gateway.signOut();
    } catch (_) {}
    if (!ref.mounted) return;
    final store = ref.read(sessionStoreProvider);
    await store.setSignedIn(false);
    await store.setCachedMe(null);
    _set(SessionState(SessionStage.signedOut, expired: expired));
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);

/// Whether this build can sign in (BR-ACC-02: email + one-time code).
final authConfiguredProvider = Provider<bool>(
  (ref) => ref.watch(authGatewayProvider).configured,
);
