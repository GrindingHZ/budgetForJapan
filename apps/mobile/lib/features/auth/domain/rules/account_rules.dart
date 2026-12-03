import '../../../../core/config/constants.dart';
import '../entities/me.dart';

/// Pure account rules (BR-ACC-03..08). No I/O.
abstract final class AccountRules {
  /// BR-ACC-03: the username as the server stores it (lower case, trimmed).
  static String normalizeUsername(String raw) => raw.trim().toLowerCase();

  /// BR-ACC-03: 3–20 of a–z, 0–9, _ and .; starts with a letter (any case typed).
  static bool isValidUsername(String raw) =>
      AppConstants.usernamePattern.hasMatch(normalizeUsername(raw));

  /// BR-ACC-04: 1–40 characters after trimming.
  static bool isValidDisplayName(String raw) {
    final t = raw.trim();
    return t.isNotEmpty && t.length <= AppConstants.displayNameMax;
  }

  /// BR-ACC-04 default: the first name on the account, else the email part
  /// before @, cut to 40 characters.
  static String defaultDisplayName({String? firstName, String? email}) {
    final first = firstName?.trim() ?? '';
    var name = first.isNotEmpty
        ? first
        : (email != null && email.contains('@') ? email.split('@').first : '');
    name = name.trim();
    if (name.length > AppConstants.displayNameMax) {
      name = name.substring(0, AppConstants.displayNameMax);
    }
    return name;
  }

  /// A suggested username from the display name or email: lower case, only
  /// allowed characters, starts with a letter, 3–20 long; empty if none.
  static String suggestUsername(String from) {
    var s = from.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_.]'), '');
    s = s.replaceFirst(RegExp(r'^[^a-z]+'), '');
    if (s.length > AppConstants.usernameMax) {
      s = s.substring(0, AppConstants.usernameMax);
    }
    return s.length >= AppConstants.usernameMin ? s : '';
  }

  /// BR-ACC-05: the username can change at most once every 30 days.
  static bool canChangeUsername(Me me, DateTime now) {
    final at = me.usernameChangeAllowedAt;
    return at == null || !now.isBefore(at);
  }

  /// BR-ACC-08: Delete account is confirmed by typing the username.
  static bool deleteConfirmed(Me me, String typed) {
    final u = me.username;
    return u != null && normalizeUsername(typed) == u.toLowerCase();
  }

  /// BR-ACC-07: a sign-in on a phone whose data belongs to another account
  /// asks "Remove this phone's data first?".
  static bool asksDifferentAccount({
    required String? lastAccountId,
    required String newAccountId,
    required bool phoneHasData,
  }) => lastAccountId != null && lastAccountId != newAccountId && phoneHasData;
}
