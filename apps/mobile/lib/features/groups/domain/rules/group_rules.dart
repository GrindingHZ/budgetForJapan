/// Why a group name is refused (BR-GRP-01: 1–40 characters).
enum GroupNameIssue { empty, tooLong }

abstract final class GroupRules {
  static const nameMax = 40;
  static const maxGroups = 5;
  static const maxMembers = 10;

  /// BR-GRP-02: 4 characters without 0, O, 1 and I.
  static final codePattern = RegExp(r'^GRP-[A-HJ-NP-Z2-9]{4}$');

  static GroupNameIssue? nameIssue(String name) {
    final n = name.trim();
    if (n.isEmpty) return GroupNameIssue.empty;
    if (n.length > nameMax) return GroupNameIssue.tooLong;
    return null;
  }

  /// A typed or scanned group code → `GRP-XXXX` (any case, `GRP-` optional,
  /// spaces ignored). Null when it is not a code.
  static String? normalizeCode(String raw) {
    final v = raw.toUpperCase().replaceAll(RegExp(r'\s'), '');
    if (v.isEmpty) return null;
    final exact = RegExp(r'^(?:GRP-?)?([A-HJ-NP-Z2-9]{4})$').firstMatch(v);
    if (exact != null) return 'GRP-${exact.group(1)}';
    // A scanned text that holds a code, e.g. "Join with GRP-7KQ2".
    final m = RegExp(r'GRP-([A-HJ-NP-Z2-9]{4})(?![A-Z0-9])').firstMatch(v);
    return m == null ? null : 'GRP-${m.group(1)}';
  }
}
