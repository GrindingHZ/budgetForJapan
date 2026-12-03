/// BR-AIX-02: replaces the account holder's own names with [ME] before a
/// notification leaves the phone. Whole words, any case, any spacing; each
/// name also in reversed word orders ("ZEIN HENSON" and "HENSON ZEIN"),
/// because banks print names both ways. Pure.
class NameMask {
  NameMask(Iterable<String> names) : _pattern = _build(names);

  static const placeholder = '[ME]';

  final RegExp? _pattern;

  String apply(String text) {
    final p = _pattern;
    return p == null ? text : text.replaceAll(p, placeholder);
  }

  static final RegExp _space = RegExp(r'\s+');
  static final RegExp _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

  static RegExp? _build(Iterable<String> names) {
    final variants = <String, List<String>>{};
    for (final name in names) {
      final words = [
        for (final w in name.trim().split(_space))
          if (w.isNotEmpty) w,
      ];
      if (words.join().split('').where(_letterOrDigit.hasMatch).length < 2) {
        continue;
      }
      for (final order in _orders(words)) {
        variants[order.join(' ').toLowerCase()] = order;
      }
    }
    if (variants.isEmpty) return null;
    final sorted = variants.values.toList()
      ..sort((a, b) => b.join(' ').length.compareTo(a.join(' ').length));
    final alternatives = [
      for (final words in sorted) words.map(RegExp.escape).join(r'\s+'),
    ];
    return RegExp(
      '(?<![\\p{L}\\p{N}])(?:${alternatives.join('|')})(?![\\p{L}\\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
  }

  static List<List<String>> _orders(List<String> words) => [
    words,
    if (words.length > 1) words.reversed.toList(),
    if (words.length > 2) [words.last, ...words.take(words.length - 1)],
  ];
}
