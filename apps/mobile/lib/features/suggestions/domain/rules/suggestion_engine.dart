import '../../../../core/config/constants.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../entities/suggestion_inputs.dart';
import '../suggestion_provider.dart';

/// Everything the engine needs for one card (TR-SUG-01).
class SuggestionInput {
  const SuggestionInput({
    required this.type,
    this.counterpartyClass = CounterpartyClass.unknown,
    this.cardCategoryId,
    this.memory = const [],
    this.crowd,
    this.ai,
    required this.categories,
    this.mostUsed = const [],
    this.ruleHint,
  });

  /// The card type (Spent or Received).
  final PaymentType type;

  /// Crowd and AI answers count for business counterparties only (BR-KEY-03).
  final CounterpartyClass counterpartyClass;

  /// The category the user already chose on this card (source 1).
  final String? cardCategoryId;

  /// The rows of the memory query (TR-SUG-02).
  final List<MemoryRow> memory;
  final CrowdResult? crowd;
  final AiGuess? ai;

  /// The user's categories that are not deleted (archived ones included).
  final List<Category> categories;

  /// The user's most used category ids of the card type, most used first.
  final List<String> mostUsed;

  /// A canonical category an exact rule suggests (Grab ride → transport).
  final String? ruleHint;
}

/// The suggestion engine of spec 5.2 (TR-SUG-01). Pure: the sources are
/// checked in order (card choice → personal memory → crowd → AI → most used),
/// the first that picks wins, and lower sources fill the remaining chip slots
/// with duplicates removed, up to 3 chips (BR-SUG-01). All thresholds come from
/// [AppConstants] and the 70/30 comparisons are integer math (TR-SUG-04).
abstract final class SuggestionEngine {
  static CardSuggestion suggest(SuggestionInput input) {
    final type = input.type;
    final byId = {for (final c in input.categories) c.id: c};
    bool pickable(String id) {
      final c = byId[id];
      return c != null && c.type == type && !c.archived;
    }

    // Source 2: personal memory (BR-MEM-01…08).
    final memory = _memory(input.memory, pickable);

    // Source 3 and 4: crowd and AI, businesses only (BR-KEY-03).
    final business = input.counterpartyClass == CounterpartyClass.business;
    String? crowdPick;
    final crowdChips = <SuggestionChip>[];
    final crowd = business ? input.crowd : null;
    if (crowd != null) {
      final picked = crowd.pickedCanonicalId;
      // BR-CRD-02: at least 5 voters; BR-CRD-04: mapped to the user's category.
      final mapped = picked == null ? null : _mapCanonical(picked, input);
      if (mapped != null && crowd.voters >= AppConstants.crowdMinVoters) {
        crowdPick = mapped;
      } else if (mapped != null) {
        crowdChips.add(
          SuggestionChip(categoryId: mapped, source: ChipSource.crowd),
        );
      }
      for (final chip in crowd.chips) {
        if (chip.share * 100 < AppConstants.chipPercent - 1e-9) continue;
        final id = _mapCanonical(chip.canonicalId, input);
        if (id == null) continue;
        crowdChips.add(
          SuggestionChip(
            categoryId: id,
            source: ChipSource.crowd,
            share: chip.share,
          ),
        );
      }
    }

    SuggestionChip? aiChip;
    final ai = business ? input.ai : null;
    // BR-AIG-01: only when memory and the crowd picked nothing. BR-AIG-03: a
    // confidence of at least 0.5 and a default category of the card's type.
    if (ai != null &&
        memory.pick == null &&
        crowdPick == null &&
        ai.confidence >= AppConstants.aiMinConfidence &&
        input.categories.any(
          (c) =>
              c.isDefault && c.type == type && c.canonicalId == ai.canonicalId,
        )) {
      final id = _mapCanonical(ai.canonicalId, input);
      // BR-AIG-04: always a chip, never picked.
      if (id != null) {
        aiChip = SuggestionChip(categoryId: id, source: ChipSource.ai);
      }
    }

    // The first source that picks wins.
    final card = input.cardCategoryId;
    final (String? pickedId, PickedSource source) = card != null
        ? (card, PickedSource.card)
        : memory.pick != null
        ? (memory.pick!.categoryId, PickedSource.memory)
        : crowdPick != null
        ? (crowdPick, PickedSource.crowd)
        : (null, PickedSource.none);

    final chips = <SuggestionChip>[];
    void add(SuggestionChip chip) {
      if (chips.length >= AppConstants.maxChips) return;
      if (chip.categoryId == pickedId || !pickable(chip.categoryId)) return;
      if (chips.any((c) => c.categoryId == chip.categoryId)) return;
      chips.add(chip);
    }

    // A pick of a lower source becomes its first chip.
    if (memory.pick != null) add(memory.pick!);
    memory.chips.forEach(add);
    if (crowdPick != null) {
      add(SuggestionChip(categoryId: crowdPick, source: ChipSource.crowd));
    }
    crowdChips.forEach(add);
    if (aiChip != null) add(aiChip);
    final hint = input.ruleHint;
    if (hint != null) {
      final id = pickable(hint) ? hint : _mapCanonical(hint, input);
      if (id != null) {
        add(SuggestionChip(categoryId: id, source: ChipSource.rule));
      }
    }
    // Source 5: nothing came from memory, crowd or AI → the most used ones.
    final nothing =
        memory.pick == null &&
        memory.chips.isEmpty &&
        crowdPick == null &&
        crowdChips.isEmpty &&
        aiChip == null;
    if (nothing) {
      for (final id in input.mostUsed) {
        add(SuggestionChip(categoryId: id, source: ChipSource.recent));
      }
    }
    return CardSuggestion(
      pickedCategoryId: pickedId,
      pickedSource: source,
      chips: List.unmodifiable(chips),
    );
  }

  /// BR-MEM-01…05. n counts every row, archived categories included (BR-MEM-05),
  /// but only pickable categories are shared out.
  static ({SuggestionChip? pick, List<SuggestionChip> chips}) _memory(
    List<MemoryRow> rows,
    bool Function(String id) pickable,
  ) {
    final n = rows.fold<int>(0, (sum, r) => sum + r.count);
    if (n == 0) return (pick: null, chips: const []); // BR-MEM-04
    SuggestionChip chipOf(MemoryRow r) => SuggestionChip(
      categoryId: r.categoryId,
      source: ChipSource.memory,
      share: r.count / n,
    );
    final usable = [
      for (final r in rows)
        if (pickable(r.categoryId)) r,
    ];
    if (n < AppConstants.memoryMinN) {
      // BR-MEM-03: no pick; each used category a chip, most recent first.
      usable.sort((a, b) => b.lastAt.compareTo(a.lastAt));
      return (
        pick: null,
        chips: [for (final r in usable.take(AppConstants.maxChips)) chipOf(r)],
      );
    }
    // BR-MEM-02: highest share first; ties go to the most recently used.
    usable.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : b.lastAt.compareTo(a.lastAt);
    });
    SuggestionChip? pick;
    final chips = <SuggestionChip>[];
    for (final (i, r) in usable.indexed) {
      // TR-SUG-04: count * 100 >= n * 70, in integers.
      if (i == 0 && r.count * 100 >= n * AppConstants.pickPercent) {
        pick = chipOf(r);
      } else if (r.count * 100 >= n * AppConstants.chipPercent) {
        chips.add(chipOf(r));
      }
    }
    return (pick: pick, chips: chips);
  }

  /// BR-CRD-04: the user's own category with [canonicalId] (the default one
  /// first, so a renamed default shows its new name). Null when the user has
  /// no pickable category with it: then the answer is ignored.
  static String? _mapCanonical(String canonicalId, SuggestionInput input) {
    String? custom;
    for (final c in input.categories) {
      if (c.type != input.type || c.archived || c.canonicalId != canonicalId) {
        continue;
      }
      if (c.isDefault) return c.id;
      custom ??= c.id;
    }
    return custom;
  }
}
