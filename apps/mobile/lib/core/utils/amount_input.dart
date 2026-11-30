import 'package:decimal/decimal.dart';

import 'money.dart';

/// Typing rules for an amount typed on the number pad (Koban AmountInput).
/// The text is the raw typed string: no "RM", no grouping.
abstract final class AmountInput {
  static const maxWholeDigits = 9;

  static final _valid = RegExp(r'^\d{0,9}(\.\d{0,2})?$');

  /// The text after a pad key: a digit, "." or [backspace]. A key that would
  /// break the rules (10 whole digits, 3 decimals, a second ".") leaves the
  /// old text. A leading "." gets a "0". Leading zeros fold ("05" → "5").
  static String press(String text, String key) {
    if (key == backspace) {
      return text.isEmpty ? text : text.substring(0, text.length - 1);
    }
    var next = text + key;
    if (next.startsWith('.')) next = '0$next';
    if (next.length > 1 && next.startsWith('0') && next[1] != '.') {
      next = next.substring(1);
    }
    return _valid.hasMatch(next) ? next : text;
  }

  static const backspace = '⌫';

  /// The amount of the text, or null for no amount or zero.
  static Decimal? toAmount(String text) {
    final v = Money.parse(text);
    return v == null || v == Decimal.zero ? null : v;
  }

  static String fromAmount(Decimal amount) =>
      amount == Decimal.zero ? '' : Money.plain(amount);
}
