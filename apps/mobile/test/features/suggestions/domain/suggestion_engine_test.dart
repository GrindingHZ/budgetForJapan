import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/domain/rules/counterparty_class.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';
import 'package:bolui/features/suggestions/domain/entities/suggestion_inputs.dart';
import 'package:bolui/features/suggestions/domain/rules/suggestion_engine.dart';
import 'package:bolui/features/suggestions/domain/suggestion_provider.dart';

import '../../../support/categories.dart';

/// Memory rows: (categoryId, count), the first row the most recent.
List<MemoryRow> rows(List<(String, int)> counts) => [
  for (final (i, (id, n)) in counts.indexed)
    MemoryRow(categoryId: id, count: n, lastAt: 1000 - i),
];

const food5 = CrowdResult(
  pickedCanonicalId: 'food',
  voters: 5,
  chips: [CrowdChip(canonicalId: 'groceries', share: 0.2)],
);

CardSuggestion suggest({
  PaymentType type = PaymentType.spent,
  CounterpartyClass cls = CounterpartyClass.business,
  String? card,
  List<MemoryRow> memory = const [],
  CrowdResult? crowd,
  AiGuess? ai,
  List<Category>? categories,
  List<String> mostUsed = const [],
  String? hint,
}) => SuggestionEngine.suggest(
  SuggestionInput(
    type: type,
    counterpartyClass: cls,
    cardCategoryId: card,
    memory: memory,
    crowd: crowd,
    ai: ai,
    categories: categories ?? defaultCategoryEntities(),
    mostUsed: mostUsed,
    ruleHint: hint,
  ),
);

List<String> chipIds(CardSuggestion s) => [
  for (final c in s.chips) c.categoryId,
];

void main() {
  group('personal memory (BR-MEM-01…08)', () {
    test(
      'TC-SUG-01 n = 10: 7 Food, 3 Groceries → Food picked; chip Groceries',
      () {
        final s = suggest(memory: rows([('food', 7), ('groceries', 3)]));
        expect(s.pickedCategoryId, 'food');
        expect(s.pickedSource, PickedSource.memory);
        expect(chipIds(s), ['groceries']);
        expect(s.chips.single.source, ChipSource.memory);
        expect(s.chips.single.share, closeTo(0.3, 1e-9));
      },
    );

    test(
      'TC-SUG-02 n = 10: 6 Food, 4 Groceries → no pick; chips Food, Groceries',
      () {
        final s = suggest(
          memory: rows([('groceries', 4), ('food', 6)]),
          mostUsed: ['shopping', 'transport'],
        );
        expect(s.pickedCategoryId, isNull);
        expect(s.pickedSource, PickedSource.none);
        expect(chipIds(s), ['food', 'groceries']);
      },
    );

    test('TC-SUG-03 n = 10: 5 / 3 / 2 → chips Food, Groceries only', () {
      final s = suggest(
        memory: rows([('food', 5), ('groceries', 3), ('shopping', 2)]),
        mostUsed: ['shopping'],
      );
      expect(s.pickedCategoryId, isNull);
      expect(chipIds(s), ['food', 'groceries']);
    });

    test('TC-SUG-04 n = 3, all Food → Food picked', () {
      final s = suggest(memory: rows([('food', 3)]));
      expect(s.pickedCategoryId, 'food');
      expect(s.pickedSource, PickedSource.memory);
    });

    test(
      'TC-SUG-05 n = 2 → no pick; both used categories as chips, most recent first',
      () {
        final s = suggest(
          memory: [
            const MemoryRow(categoryId: 'food', count: 1, lastAt: 10),
            const MemoryRow(categoryId: 'groceries', count: 1, lastAt: 20),
          ],
        );
        expect(s.pickedCategoryId, isNull);
        expect(chipIds(s), ['groceries', 'food']);
        expect(s.chips.every((c) => c.source == ChipSource.memory), isTrue);
      },
    );

    test('BR-MEM-03 n = 2 of one category → no pick; one chip', () {
      final s = suggest(memory: rows([('food', 2)]));
      expect(s.pickedCategoryId, isNull);
      expect(chipIds(s), ['food']);
    });

    test(
      'BR-MEM-04 n = 0 → memory gives nothing; most used fill the chips',
      () {
        final s = suggest(mostUsed: ['food', 'transport', 'bills', 'shopping']);
        expect(s.pickedCategoryId, isNull);
        expect(chipIds(s), ['food', 'transport', 'bills']);
        expect(s.chips.every((c) => c.source == ChipSource.recent), isTrue);
      },
    );

    test(
      'TC-SUG-09 top category archived: counts in n, not shown, not picked',
      () {
        final cats = [
          ...defaultCategoryEntities(),
          customCategory('mamak', 'Mamak', archived: true),
        ];
        final s = suggest(
          memory: rows([('mamak', 8), ('food', 2)]),
          categories: cats,
        );
        // n = 10; Food 2/10 = 20%: no pick, no chip.
        expect(s.pickedCategoryId, isNull);
        expect(chipIds(s), isNot(contains('mamak')));
        expect(chipIds(s), isEmpty);
      },
    );

    test(
      'BR-MEM-05 archived categories count in n: 7 archived + 3 Food stays a chip',
      () {
        final cats = [
          ...defaultCategoryEntities(),
          customCategory('old', 'Old', archived: true),
        ];
        final s = suggest(
          memory: rows([('old', 7), ('food', 3)]),
          categories: cats,
        );
        expect(s.pickedCategoryId, isNull);
        expect(chipIds(s), ['food']);
      },
    );

    test(
      'TC-SUG-10 69 of 100 → no pick; 70 of 100 → pick (integer comparison)',
      () {
        final no = suggest(memory: rows([('food', 69), ('groceries', 31)]));
        expect(no.pickedCategoryId, isNull);
        expect(chipIds(no), ['food', 'groceries']);
        final yes = suggest(memory: rows([('food', 70), ('groceries', 30)]));
        expect(yes.pickedCategoryId, 'food');
        expect(chipIds(yes), ['groceries']);
      },
    );

    test('TR-SUG-04 29 of 100 is no chip, 30 of 100 is', () {
      final s = suggest(
        memory: rows([('food', 41), ('groceries', 30), ('shopping', 29)]),
      );
      expect(chipIds(s), ['food', 'groceries']);
    });

    test('BR-MEM-02 ties go to the most recently used', () {
      final s = suggest(
        memory: [
          const MemoryRow(categoryId: 'food', count: 4, lastAt: 10),
          const MemoryRow(categoryId: 'groceries', count: 4, lastAt: 20),
          const MemoryRow(categoryId: 'shopping', count: 2, lastAt: 30),
        ],
      );
      expect(chipIds(s), ['groceries', 'food']);
    });

    test('BR-MEM-08 a person counterparty: memory still picks', () {
      final s = suggest(
        cls: CounterpartyClass.person,
        memory: rows([('food', 3)]),
      );
      expect(s.pickedCategoryId, 'food');
    });

    test('BR-CAT-01 a row of a category of the other type is skipped', () {
      final s = suggest(
        type: PaymentType.received,
        memory: rows([('income', 3), ('food', 1)]),
      );
      expect(s.pickedCategoryId, 'income'); // 3 of 4 = 75%
      expect(chipIds(s), isNot(contains('food')));
    });

    test(
      'the card choice (source 1) wins; a memory pick becomes the first chip',
      () {
        final s = suggest(
          card: 'groceries',
          memory: rows([('food', 7), ('groceries', 3)]),
        );
        expect(s.pickedCategoryId, 'groceries');
        expect(s.pickedSource, PickedSource.card);
        expect(chipIds(s), ['food']);
      },
    );
  });

  group('crowd directory (BR-CRD-02, BR-CRD-04)', () {
    test(
      'TC-SUG-11 5 voters, 4 Food (80%) → picked with "Most people pick"; 4 voters → not picked',
      () {
        final picked = suggest(crowd: food5);
        expect(picked.pickedCategoryId, 'food');
        expect(picked.pickedSource, PickedSource.crowd);
        final four = suggest(
          crowd: const CrowdResult(pickedCanonicalId: 'food', voters: 4),
        );
        expect(four.pickedCategoryId, isNull);
        expect(four.pickedSource, PickedSource.none);
        expect(chipIds(four), ['food']);
      },
    );

    test('crowd chips need ≥ 30%; they fill after the pick', () {
      final s = suggest(
        crowd: const CrowdResult(
          voters: 10,
          chips: [
            CrowdChip(canonicalId: 'food', share: 0.5),
            CrowdChip(canonicalId: 'groceries', share: 0.3),
            CrowdChip(canonicalId: 'shopping', share: 0.2),
          ],
        ),
      );
      expect(s.pickedCategoryId, isNull);
      expect(chipIds(s), ['food', 'groceries']);
      expect(s.chips.every((c) => c.source == ChipSource.crowd), isTrue);
    });

    test(
      'TC-SUG-12 personal memory picked and crowd disagrees → personal pick wins; crowd fills chips',
      () {
        final s = suggest(
          memory: rows([('groceries', 3)]),
          crowd: const CrowdResult(
            pickedCanonicalId: 'food',
            voters: 9,
            chips: [CrowdChip(canonicalId: 'shopping', share: 0.3)],
          ),
        );
        expect(s.pickedCategoryId, 'groceries');
        expect(s.pickedSource, PickedSource.memory);
        expect(chipIds(s), ['food', 'shopping']);
        expect(s.chips.first.source, ChipSource.crowd);
      },
    );

    test(
      'TC-SUG-13 crowd picks food; Food renamed "Makan" → "Makan" picked; no food → ignored',
      () {
        final renamed = withCategory(
          defaultCategoryEntities(),
          'food',
          (c) => copyCategory(c, name: 'Makan'),
        );
        final s = suggest(crowd: food5, categories: renamed);
        expect(s.pickedCategoryId, 'food');
        expect(
          renamed.firstWhere((c) => c.id == s.pickedCategoryId).name,
          'Makan',
        );

        final noFood = [
          for (final c in defaultCategoryEntities())
            if (c.id != 'food') c,
        ];
        final ignored = suggest(crowd: food5, categories: noFood);
        expect(ignored.pickedCategoryId, isNull);
        expect(ignored.pickedSource, PickedSource.none);
      },
    );

    test(
      'BR-CRD-04 a custom category that works like food takes the crowd pick when food is gone',
      () {
        final cats = [
          for (final c in defaultCategoryEntities())
            if (c.id != 'food') c,
          customCategory('makan', 'Makan', canonicalId: 'food'),
        ];
        expect(
          suggest(crowd: food5, categories: cats).pickedCategoryId,
          'makan',
        );
      },
    );

    test('BR-KEY-03 the crowd counts for businesses only', () {
      for (final cls in [CounterpartyClass.person, CounterpartyClass.unknown]) {
        final s = suggest(cls: cls, crowd: food5);
        expect(s.pickedCategoryId, isNull);
        expect(chipIds(s), isEmpty);
      }
    });

    test('BR-AIG-03 the card\'s AI reading counts for any counterparty', () {
      for (final cls in CounterpartyClass.values) {
        final s = suggest(
          cls: cls,
          ai: const AiGuess(canonicalId: 'transport', confidence: 0.9),
        );
        expect(
          (s.pickedCategoryId, s.pickedSource),
          ('transport', PickedSource.ai),
        );
      }
    });
  });

  group('AI guess (BR-AIG-03, BR-AIG-04)', () {
    test(
      'TC-SUG-14 confidence 0.49 → nothing; 0.50 → picked as "Suggested by AI"',
      () {
        final low = suggest(
          ai: const AiGuess(canonicalId: 'food', confidence: 0.49),
        );
        expect(low.pickedSource, PickedSource.none);
        expect(low.chips.where((c) => c.source == ChipSource.ai), isEmpty);
        final ok = suggest(
          ai: const AiGuess(canonicalId: 'food', confidence: 0.50),
        );
        expect(ok.pickedCategoryId, 'food');
        expect(ok.pickedSource, PickedSource.ai);
        expect(chipIds(ok), isNot(contains('food')));
      },
    );

    test(
      'BR-AIG-03 an id that is not a default category of the card type gives no chip',
      () {
        final wrongType = suggest(
          ai: const AiGuess(canonicalId: 'income', confidence: 0.9),
        );
        expect(chipIds(wrongType), isEmpty);
        final unknown = suggest(
          ai: const AiGuess(canonicalId: 'crypto', confidence: 0.9),
        );
        expect(chipIds(unknown), isEmpty);
      },
    );

    test(
      'BR-AIG-04 memory picks over the AI; the AI is the first chip after memory',
      () {
        final s = suggest(
          memory: rows([('groceries', 3)]),
          crowd: food5,
          ai: const AiGuess(canonicalId: 'transport', confidence: 0.9),
        );
        expect(
          (s.pickedCategoryId, s.pickedSource),
          ('groceries', PickedSource.memory),
        );
        expect(s.chips.map((c) => (c.categoryId, c.source)), [
          ('transport', ChipSource.ai),
          ('food', ChipSource.crowd),
        ]);
      },
    );

    test('BR-AIG-04 the AI picks over the crowd; the crowd pick is a chip', () {
      final s = suggest(
        crowd: food5,
        ai: const AiGuess(canonicalId: 'transport', confidence: 0.9),
      );
      expect(
        (s.pickedCategoryId, s.pickedSource),
        ('transport', PickedSource.ai),
      );
      expect(s.chips.map((c) => (c.categoryId, c.source)), [
        ('food', ChipSource.crowd),
      ]);
    });

    test(
      'BR-SUG-02 the AI category is a chip next to a category the user tapped',
      () {
        final s = suggest(
          card: 'groceries',
          ai: const AiGuess(canonicalId: 'food', confidence: 0.8),
        );
        expect(s.pickedCategoryId, 'groceries');
        expect(s.pickedSource, PickedSource.card);
        expect(chipIds(s), ['food']);
      },
    );
  });

  group('chips (BR-SUG-01)', () {
    test(
      'lower sources fill the remaining slots, duplicates removed, at most 3',
      () {
        final s = suggest(
          memory: rows([('food', 1), ('groceries', 1)]),
          crowd: const CrowdResult(
            voters: 3,
            chips: [
              CrowdChip(canonicalId: 'food', share: 0.6),
              CrowdChip(canonicalId: 'shopping', share: 0.4),
            ],
          ),
          ai: const AiGuess(canonicalId: 'transport', confidence: 0.9),
        );
        expect(chipIds(s), ['food', 'groceries', 'shopping']);
        expect(s.chips.map((c) => c.source), [
          ChipSource.memory,
          ChipSource.memory,
          ChipSource.crowd,
        ]);
      },
    );

    test(
      'the picked category is never a chip; archived ones are never offered',
      () {
        final cats = withCategory(
          [
            ...defaultCategoryEntities(),
            customCategory('x', 'X', archived: true),
          ],
          'x',
          (c) => c,
        );
        final s = suggest(
          card: 'food',
          categories: cats,
          mostUsed: ['food', 'x', 'bills'],
        );
        expect(chipIds(s), ['bills']);
      },
    );

    test('a rule hint is a chip before the most used ones', () {
      final s = suggest(hint: 'transport', mostUsed: ['food', 'transport']);
      expect(chipIds(s), ['transport', 'food']);
      expect(s.chips.first.source, ChipSource.rule);
    });
  });
}
