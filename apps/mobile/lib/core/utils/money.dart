import 'package:decimal/decimal.dart';

/// Money is an exact decimal with 2 places, never a double (0, BRIEF).
/// Shown as "RM 12.50", a received amount as "+ RM 12.50".
abstract final class Money {
  static const int scale = 2;
  static const String currency = 'MYR';

  static final Decimal zero = Decimal.zero;

  /// Round to 2 places, half away from zero (Koban AmountFormatter.toMoney).
  static Decimal round(Decimal v) => v.round(scale: scale);

  /// "12.50": the wire and database text.
  static String plain(Decimal v) => round(v).toStringAsFixed(scale);

  /// "1,234.50" for screens.
  static String grouped(Decimal v) {
    final fixed = plain(v);
    final negative = fixed.startsWith('-');
    final unsigned = negative ? fixed.substring(1) : fixed;
    final dot = unsigned.indexOf('.');
    final whole = unsigned.substring(0, dot);
    final withCommas = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'),
      (_) => ',',
    );
    return '${negative ? '-' : ''}$withCommas${unsigned.substring(dot)}';
  }

  /// "RM 12.50".
  static String rm(Decimal v) => 'RM ${grouped(v)}';

  /// "+ RM 12.50" for a received amount, "RM 12.50" for a spent one.
  static String signed(Decimal v, {required bool received}) =>
      received ? '+ ${rm(v)}' : rm(v);

  /// Read typed text such as "1,234.5". Null when it is not a number.
  static Decimal? parse(String raw) {
    final cleaned = raw.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final value = Decimal.tryParse(cleaned);
    return value == null ? null : round(value);
  }

  /// Parse stored text. Throws on bad text: stored money is always valid.
  static Decimal fromText(String text) => round(Decimal.parse(text));
}
