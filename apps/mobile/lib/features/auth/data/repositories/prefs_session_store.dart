import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/me.dart';
import '../../domain/repositories/session_repositories.dart';
import '../models/me_dto.dart';

/// Settings keys of the session.
abstract final class SessionKeys {
  /// The flag the capture isolate reads (capture's `SessionFlags.signedInKey`;
  /// a test checks both stay the same).
  static const signedIn = 'auth_signed_in';
  static const method = 'auth_method';
  static const me = 'auth_me';
  static const lastAccountId = 'auth_last_account_id';
}

class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  @override
  Future<AuthMethod?> method() async =>
      AuthMethod.fromName(await _prefs.getString(SessionKeys.method));

  @override
  Future<void> setMethod(AuthMethod? method) => method == null
      ? _prefs.remove(SessionKeys.method)
      : _prefs.setString(SessionKeys.method, method.name);

  @override
  Future<Me?> cachedMe() async {
    final raw = await _prefs.getString(SessionKeys.me);
    if (raw == null) return null;
    try {
      return MeDto.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      ).toEntity();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> setCachedMe(Me? me) => me == null
      ? _prefs.remove(SessionKeys.me)
      : _prefs.setString(SessionKeys.me, jsonEncode(MeDto.fromEntity(me)));

  @override
  Future<String?> lastAccountId() =>
      _prefs.getString(SessionKeys.lastAccountId);

  @override
  Future<void> setLastAccountId(String id) =>
      _prefs.setString(SessionKeys.lastAccountId, id);

  @override
  Future<bool> signedIn() async =>
      await _prefs.getBool(SessionKeys.signedIn) ?? false;

  @override
  Future<void> setSignedIn(bool value) =>
      _prefs.setBool(SessionKeys.signedIn, value);
}
