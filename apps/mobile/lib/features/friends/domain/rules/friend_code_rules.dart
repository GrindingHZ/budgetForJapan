/// The friend QR (BR-FRD-01): a link `bolui://friend/<code>` that holds the
/// friend code, never an email.
abstract final class FriendCodeRules {
  static const scheme = 'bolui';
  static const host = 'friend';

  static final _code = RegExp(r'^[A-Za-z0-9]{4,32}$');

  /// The link of [code].
  static String link(String code) => '$scheme://$host/$code';

  /// The code of a scanned or typed value: a `bolui://friend/<code>` link or a
  /// bare code. Null when it is neither.
  static String? parse(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri != null && uri.scheme == scheme) {
      if (uri.host != host) return null;
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segs.length != 1) return null;
      return _code.hasMatch(segs.single) ? segs.single : null;
    }
    if (v.contains('://')) return null;
    return _code.hasMatch(v) ? v : null;
  }
}
