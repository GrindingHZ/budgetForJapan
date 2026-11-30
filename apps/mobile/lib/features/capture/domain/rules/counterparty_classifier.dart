import '../../../../core/config/constants.dart';
import 'counterparty_class.dart';
import 'payment_rules.dart';

/// BR-KEY-02: the counterparty class of a payment. The first check that applies decides.
abstract final class CounterpartyClassifier {
  static RegExp _wordsPattern(List<String> words) {
    final alternatives = words.map(RegExp.escape).join('|');
    // Whole words: no letter or digit right before or after.
    return RegExp(
      '(?<![\\p{L}\\p{N}])(?:$alternatives)(?![\\p{L}\\p{N}])',
      caseSensitive: false,
      unicode: true,
    );
  }

  static final RegExp _business = _wordsPattern(CounterpartyWords.business);
  static final RegExp _person = _wordsPattern(CounterpartyWords.personMarkers);

  /// [override] is the user's own setting for the key ("This is a shop" /
  /// "This is a person"); it always wins. [kind] is the exact rule's kind.
  /// [rawName] is the counterparty name as the notification wrote it.
  static CounterpartyClass classify({
    String? rawName,
    RuleKind? kind,
    CounterpartyClass? override,
  }) {
    if (override != null) return override;
    switch (kind) {
      case RuleKind.business:
        return CounterpartyClass.business;
      case RuleKind.person:
        return CounterpartyClass.person;
      case RuleKind.merchantPayment:
        return _person.hasMatch(rawName ?? '')
            ? CounterpartyClass.person
            : CounterpartyClass.business;
      case null:
        break;
    }
    final name = rawName ?? '';
    if (name.trim().isEmpty) return CounterpartyClass.unknown;
    if (_business.hasMatch(name)) return CounterpartyClass.business;
    if (_person.hasMatch(name)) return CounterpartyClass.person;
    return CounterpartyClass.unknown;
  }
}
