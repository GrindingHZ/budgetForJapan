import '../../../core/config/constants.dart';
import '../../categories/domain/repositories/category_repository.dart';
import '../../payments/domain/repositories/payment_repository.dart';
import '../domain/suggestion_provider.dart';

/// A simple [SuggestionProvider] until the SuggestionEngine lands: the card's
/// own category is picked (source 1); the chips are the rule's hint and then
/// the user's most used categories of the card's type (5.2 row 5).
class MostUsedSuggestionProvider implements SuggestionProvider {
  MostUsedSuggestionProvider(this._payments, this._categories);

  final PaymentRepository _payments;
  final CategoryRepository _categories;

  @override
  Stream<CardSuggestion> watch(SuggestionRequest request) async* {
    final pickable = {
      for (final c in await _categories.pickable(request.type)) c.id,
    };
    await for (final used in _payments.watchMostUsedCategoryIds(
      request.type,
      AppConstants.maxChips + 1,
    )) {
      final picked = request.cardCategoryId;
      final chips = <SuggestionChip>[];
      void add(String id, ChipSource source) {
        if (chips.length >= AppConstants.maxChips) return;
        if (id == picked || !pickable.contains(id)) return;
        if (chips.any((c) => c.categoryId == id)) return;
        chips.add(SuggestionChip(categoryId: id, source: source));
      }

      final hint = request.categoryHint;
      if (hint != null) add(hint, ChipSource.rule);
      for (final id in used) {
        add(id, ChipSource.recent);
      }
      yield CardSuggestion(
        pickedCategoryId: picked,
        pickedSource: picked == null ? PickedSource.none : PickedSource.card,
        chips: chips,
      );
    }
  }
}
