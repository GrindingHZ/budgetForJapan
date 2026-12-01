/// BR-KEY-01: the counterparty key, the normalised name used for memory and matching.
/// Pure: both isolates and the suggestion engine use it.
abstract final class CounterpartyKey {
  static const Map<String, String> _accents = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'ā': 'a',
    'ç': 'c',
    'č': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ē': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ī': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'ō': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ū': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'ß': 'ss',
    'æ': 'ae',
    'œ': 'oe',
  };

  /// A branch name follows " - ", " @ ", " | " or "(".
  static final RegExp _branch = RegExp(r'\s-\s|\s@\s|\s\|\s|\(');

  /// Legal endings at the end of the name.
  static final RegExp _legalEnding = RegExp(
    r'(?:^|\s)(?:sdn\.?\s*bhd\.?|s/b|bhd\.?|berhad|plt)\.?\s*$',
  );

  /// Punctuation other than "&" (and letters, digits, spaces).
  static final RegExp _punctuation = RegExp(r'[^a-z0-9&\s]');
  static final RegExp _spaces = RegExp(r'\s+');

  /// The key of [cleanedName] (already cleaned by MerchantNormalizer, BR-CAP-07).
  /// A null or blank name gives the empty key.
  static String of(String? cleanedName) {
    if (cleanedName == null) return '';
    var s = _fold(cleanedName.toLowerCase());
    final cut = _branch.firstMatch(s);
    if (cut != null) s = s.substring(0, cut.start);
    s = _stripEndings(s.trim());
    s = s.replaceAll(_punctuation, ' ').replaceAll(_spaces, ' ').trim();
    s = _stripEndings(s);
    return s.replaceAll(_spaces, ' ').trim();
  }

  static String _stripEndings(String s) {
    var value = s;
    while (true) {
      final next = value.replaceFirst(_legalEnding, '').trim();
      if (next == value) return value;
      value = next;
    }
  }

  static String _fold(String s) {
    final b = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      b.write(_accents[ch] ?? ch);
    }
    return b.toString();
  }
}
