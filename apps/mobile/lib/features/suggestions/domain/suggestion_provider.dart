import '../../capture/domain/rules/counterparty_class.dart';
import '../../payments/domain/entities/payment_type.dart';
import 'entities/suggestion_inputs.dart';

/// Where a picked category came from (TR-SUG-01).
enum PickedSource { card, memory, ai, crowd, none }

/// Where a chip came from (TR-SUG-01). [rule] is an exact rule's hint
/// (Grab ride → transport).
enum ChipSource { memory, crowd, ai, recent, rule }

/// One one-tap option on a card.
class SuggestionChip {
  const SuggestionChip({
    required this.categoryId,
    required this.source,
    this.share,
  });

  final String categoryId;
  final ChipSource source;

  /// 0…1 for memory and crowd chips.
  final double? share;

  @override
  bool operator ==(Object other) =>
      other is SuggestionChip &&
      other.categoryId == categoryId &&
      other.source == source &&
      other.share == share;

  @override
  int get hashCode => Object.hash(categoryId, source, share);

  @override
  String toString() => 'Chip($categoryId, ${source.name})';
}

/// The suggestion of one card: the picked category and up to 3 chips (5.2).
class CardSuggestion {
  const CardSuggestion({
    this.pickedCategoryId,
    this.pickedSource = PickedSource.none,
    this.chips = const [],
  });

  static const empty = CardSuggestion();

  final String? pickedCategoryId;
  final PickedSource pickedSource;
  final List<SuggestionChip> chips;

  @override
  bool operator ==(Object other) =>
      other is CardSuggestion &&
      other.pickedCategoryId == pickedCategoryId &&
      other.pickedSource == pickedSource &&
      _listEquals(other.chips, chips);

  @override
  int get hashCode =>
      Object.hash(pickedCategoryId, pickedSource, Object.hashAll(chips));
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// What the provider needs to know about one card.
class SuggestionRequest {
  const SuggestionRequest({
    required this.counterpartyKey,
    required this.type,
    required this.counterpartyClass,
    this.cardCategoryId,
    this.categoryHint,
    this.ai,
  });

  final String counterpartyKey;
  final PaymentType type;
  final CounterpartyClass counterpartyClass;

  /// The category the user already chose on this card (source 1).
  final String? cardCategoryId;

  /// A canonical category an exact rule suggests.
  final String? categoryHint;

  /// The category of the card's AI reading (BR-AIG-03).
  final AiGuess? ai;

  @override
  bool operator ==(Object other) =>
      other is SuggestionRequest &&
      other.ai == ai &&
      other.counterpartyKey == counterpartyKey &&
      other.type == type &&
      other.counterpartyClass == counterpartyClass &&
      other.cardCategoryId == cardCategoryId &&
      other.categoryHint == categoryHint;

  @override
  int get hashCode => Object.hash(
    counterpartyKey,
    type,
    counterpartyClass,
    cardCategoryId,
    categoryHint,
    ai,
  );
}

/// The seam between Check payments and the suggestion engine (5.2, TR-SUG-01).
/// The stream emits at once with what is known, then again when late answers
/// (crowd, AI) arrive (BR-SUG-02). It never blocks a card.
///
/// The app wires it in `suggestionProviderProvider` (core/di/repositories.dart)
/// with the engine-backed provider (SuggestionEngine, TR-SUG-01).
abstract interface class SuggestionProvider {
  Stream<CardSuggestion> watch(SuggestionRequest request);
}
