/// Notification skeletons (ADR 0025): a port of
/// services/api/src/modules/capture/skeleton.ts. Both give the same output for
/// every case in packages/api-contract/fixtures/skeleton-vectors.json. Pure.
library;

const String _amountSrc =
    r'(?:RM|MYR) ?\d[\d,]*(?:\.\d+)?|\d[\d,]*(?:\.\d+)? ?(?:MYR|RM)(?![A-Za-z])';
final RegExp _amountToken = RegExp(
  '(?<![A-Za-z0-9])(?:$_amountSrc)',
  caseSensitive: false,
);
final RegExp _digits = RegExp(r'\d+');
final RegExp _token = RegExp(r'\{(CP|AMT|N)\}');
final RegExp _space = RegExp(r'\s+');
final RegExp _private = RegExp('[-]');
final RegExp _special = RegExp(r'[.*+?^${}()|[\]\\/]');
final RegExp _number = RegExp(r'\d[\d,]*(?:\.\d+)?');

const int _maxSafeInteger = 9007199254740991;

/// Whitespace collapsed and trimmed; braces become parentheses so only tokens
/// use them, and the private-use characters [skeletonOf] works with are dropped.
String prep(String? s) => (s ?? '')
    .replaceAll(_space, ' ')
    .trim()
    .replaceAll('{', '(')
    .replaceAll('}', ')')
    .replaceAll(_private, '');

String _escape(String s) => s.replaceAllMapped(_special, (m) => '\\${m[0]}');

/// Whole occurrences of [cp] (lower case): not inside a longer word or number.
RegExp _cpPattern(String cp) => RegExp(
  r'(?<![\p{L}\p{N}])' + _escape(cp) + r'(?![\p{L}\p{N}])',
  unicode: true,
);

/// The skeleton of one field: lower case, the counterparty as {CP}, each
/// amount as {AMT} and every other digit run as {N}.
String skeletonOf(String? s, [String? counterparty]) {
  var p = prep(s).toLowerCase();
  final cp = prep(counterparty).toLowerCase();
  if (cp.length >= 2) p = p.replaceAll(_cpPattern(cp), '');
  p = p.replaceAll(_amountToken, '').replaceAll(_digits, '');
  return p
      .replaceAll('', '{CP}')
      .replaceAll('', '{AMT}')
      .replaceAll('', '{N}');
}

/// Whether [counterparty] occurs in the title or the text (case and spacing
/// ignored).
bool counterpartyOccurs(String? title, String text, String counterparty) {
  final cp = prep(counterparty).toLowerCase();
  if (cp.length < 2) return false;
  final re = _cpPattern(cp);
  return [title, text].any((f) => re.hasMatch(prep(f).toLowerCase()));
}

/// Sen of an amount as written ("RM1,234.5" is 123450); null when it is not one.
int? amountSenOf(String written) {
  final m = _number.firstMatch(written);
  if (m == null) return null;
  final parts = m[0]!.replaceAll(',', '').split('.');
  final frac = '${parts.length > 1 ? parts[1] : ''}00'.substring(0, 2);
  final sen = BigInt.parse(parts[0]) * BigInt.from(100) + BigInt.parse(frac);
  return sen > BigInt.from(_maxSafeInteger) ? null : sen.toInt();
}

/// The amounts of a field in order of appearance, in sen.
List<int?> amountsOf(String? s) => [
  for (final m in _amountToken.allMatches(prep(s))) amountSenOf(m[0]!),
];

/// Which {AMT} holds the payment amount: amounts of the text first, then of
/// the title. The first with exactly [amountSen] wins; null when none has it.
int? amountIndexOf(String? title, String text, int amountSen) {
  final i = [...amountsOf(text), ...amountsOf(title)].indexOf(amountSen);
  return i < 0 ? null : i;
}

/// A field skeleton as an anchored, case-insensitive regex over prep(field).
RegExp compileSkeleton(String skeleton) {
  final src = StringBuffer();
  var last = 0;
  for (final m in _token.allMatches(skeleton)) {
    src
      ..write(_escape(skeleton.substring(last, m.start)))
      ..write(switch (m[1]) {
        'CP' => '(.+?)',
        'AMT' => '($_amountSrc)',
        _ => r'\d+',
      });
    last = m.end;
  }
  src.write(_escape(skeleton.substring(last)));
  return RegExp('^$src\$', caseSensitive: false);
}

/// What a template read from a notification.
class SkeletonMatch {
  const SkeletonMatch({required this.counterparty, required this.amountSen});

  final String? counterparty;
  final int? amountSen;

  @override
  bool operator ==(Object other) =>
      other is SkeletonMatch &&
      other.counterparty == counterparty &&
      other.amountSen == amountSen;

  @override
  int get hashCode => Object.hash(counterparty, amountSen);

  @override
  String toString() => 'SkeletonMatch($counterparty, $amountSen)';
}

/// Reads a notification with a template ([title] and [body] skeletons). Null
/// when the title or the text does not fit. The counterparty is the first
/// {CP} of the text, else of the title.
SkeletonMatch? matchTemplate({
  required String title,
  required String body,
  required int? amountIndex,
  required String? notificationTitle,
  required String text,
}) {
  ({List<String> cps, List<String> amts})? groups(String skeleton, String v) {
    final m = compileSkeleton(skeleton).firstMatch(prep(v));
    if (m == null) return null;
    final cps = <String>[];
    final amts = <String>[];
    var g = 0;
    for (final t in _token.allMatches(skeleton)) {
      if (t[1] == 'N') continue;
      g++;
      (t[1] == 'CP' ? cps : amts).add(m[g]!);
    }
    return (cps: cps, amts: amts);
  }

  final b = groups(body, text);
  if (b == null) return null;
  final h = groups(title, notificationTitle ?? '');
  if (h == null) return null;
  final cp = (b.cps.isNotEmpty ? b.cps.first : h.cps.firstOrNull)?.trim();
  final amounts = [...b.amts, ...h.amts];
  final i = amountIndex;
  return SkeletonMatch(
    counterparty: cp == null || cp.isEmpty ? null : cp,
    amountSen: i != null && i < amounts.length ? amountSenOf(amounts[i]) : null,
  );
}
