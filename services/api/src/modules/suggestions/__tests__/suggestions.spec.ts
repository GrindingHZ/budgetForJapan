import type { CategoryGuesser } from '../../ai/ai.types';
import { AiCategoryCacheRepository } from '../ai-category-cache.repository';
import { CrowdResult } from '../crowd.rules';
import { CrowdDirectoryService } from '../crowd-directory.service';
import {
  crowdView,
  dedupeItems,
  isAiChip,
  isCounterpartyKey,
  milliToString,
  needsAiGuess,
  toMilli,
  validateGuesses,
} from '../suggestions.rules';
import { SuggestionsService } from '../suggestions.service';

describe('suggestions.rules', () => {
  it('key shape (BR-KEY-01)', () => {
    for (const ok of ['jaya grocer', 'a&w', '99 speedmart', '老友记 kopitiam', 'x']) {
      expect(isCounterpartyKey(ok)).toBe(true);
    }
    for (const bad of [
      '',
      'Jaya Grocer',
      ' jaya',
      'jaya  grocer',
      'jaya-grocer',
      'a'.repeat(121),
    ]) {
      expect(isCounterpartyKey(bad)).toBe(false);
    }
  });

  it('dedupes key + type, keeping order', () => {
    expect(
      dedupeItems([
        { key: 'a', type: 'spent' },
        { key: 'a', type: 'received' },
        { key: 'a', type: 'spent' },
      ]),
    ).toEqual([
      { key: 'a', type: 'spent' },
      { key: 'a', type: 'received' },
    ]);
  });

  it('TC-SUG-14: 0.49 gives no chip, 0.50 a chip (integer thousandths)', () => {
    expect(isAiChip(toMilli(0.49))).toBe(false);
    expect(isAiChip(toMilli(0.4999))).toBe(false);
    expect(isAiChip(toMilli(0.5))).toBe(true);
    expect(toMilli(0.57)).toBe(570);
    expect(toMilli(1)).toBe(1000);
    expect(milliToString(620)).toBe('0.620');
  });

  it('TC-SUG-15 / TR-AI-08: unknown keys, bad ids, retired ids and bad confidences are dropped', () => {
    const valid = validateGuesses(
      'spent',
      ['jaya grocer', 'zus coffee', 'tnb', 'shell', 'mydin', 'odd'],
      [
        { key: 'jaya grocer', categoryId: 'groceries', confidence: 0.9 },
        { key: 'not sent', categoryId: 'food', confidence: 0.9 },
        { key: 'jaya grocer', categoryId: 'food', confidence: 0.9 }, // second answer for a key
        { key: 'zus coffee', categoryId: 'income', confidence: 0.9 }, // other type
        { key: 'tnb', categoryId: 'transfer_out', confidence: 0.9 }, // retired (ADR 0022)
        { key: 'shell', categoryId: 'transport', confidence: 1.2 },
        { key: 'mydin', categoryId: 'groceries', confidence: Number.NaN },
        { key: 'odd', categoryId: 'groceries', confidence: '0.9' },
      ],
    );
    expect(valid).toEqual([{ key: 'jaya grocer', canonicalId: 'groceries', confidenceMilli: 900 }]);
    expect(
      validateGuesses('received', ['acme'], [{ key: 'acme', categoryId: 'income', confidence: 0 }]),
    ).toEqual([{ key: 'acme', canonicalId: 'income', confidenceMilli: 0 }]);
  });

  it('crowd view and when the AI runs (BR-AIG-01)', () => {
    const picked: CrowdResult = { voters: 5, pickedCanonicalId: 'food', chips: [] };
    const chips: CrowdResult = {
      voters: 4,
      pickedCanonicalId: null,
      chips: [{ canonicalId: 'food', votes: 4, share: 1 }],
    };
    expect(needsAiGuess(picked)).toBe(false);
    expect(needsAiGuess(chips)).toBe(true);
    expect(needsAiGuess(undefined)).toBe(true);
    expect(crowdView(chips)).toEqual({
      pickedCanonicalId: null,
      voters: 4,
      chips: [{ canonicalId: 'food', share: 1 }],
    });
    expect(crowdView({ voters: 0, pickedCanonicalId: null, chips: [] })).toBeNull();
    expect(crowdView(undefined)).toBeNull();
  });
});

describe('SuggestionsService.lookup (BR-CRD-02, BR-AIG-01..05)', () => {
  const now = new Date('2026-11-30T00:00:00.000Z');
  function setup(crowd: Record<string, CrowdResult> = {}) {
    const crowdSvc = {
      lookup: jest.fn(async () => new Map(Object.entries(crowd))),
    } as unknown as CrowdDirectoryService;
    const cache = {
      findFresh: jest.fn().mockResolvedValue([]),
      upsert: jest.fn().mockResolvedValue(undefined),
    } as unknown as jest.Mocked<AiCategoryCacheRepository>;
    const guesser = { guess: jest.fn() } as jest.Mocked<CategoryGuesser>;
    const svc = new SuggestionsService(crowdSvc, cache, guesser, { now: () => now });
    return { svc, cache, guesser };
  }

  it('TC-SUG-11: a crowd pick skips the AI; below 5 voters the AI is asked', async () => {
    const { svc, guesser } = setup({
      'spent:zus coffee': { voters: 5, pickedCanonicalId: 'food', chips: [] },
      'spent:tealive': {
        voters: 4,
        pickedCanonicalId: null,
        chips: [{ canonicalId: 'food', votes: 4, share: 1 }],
      },
    });
    guesser.guess.mockResolvedValue({
      model: 'fake',
      results: [{ key: 'tealive', categoryId: 'food', confidence: 0.8 }],
    });
    const out = await svc.lookup([
      { key: 'zus coffee', type: 'spent' },
      { key: 'tealive', type: 'spent' },
    ]);
    expect(out).toEqual([
      {
        key: 'zus coffee',
        type: 'spent',
        crowd: { pickedCanonicalId: 'food', voters: 5, chips: [] },
        ai: null,
      },
      {
        key: 'tealive',
        type: 'spent',
        crowd: { pickedCanonicalId: null, voters: 4, chips: [{ canonicalId: 'food', share: 1 }] },
        ai: { canonicalId: 'food', confidence: 0.8 },
      },
    ]);
    expect(guesser.guess).toHaveBeenCalledWith('spent', ['tealive']);
  });

  it('BR-AIG-05: fresh cache rows answer without an AI call; misses are one request per type', async () => {
    const { svc, cache, guesser } = setup();
    cache.findFresh.mockResolvedValue([
      { key: 'jaya grocer', type: 'spent', canonicalId: 'groceries', confidenceMilli: 900 },
      { key: 'acme', type: 'spent', canonicalId: 'other', confidenceMilli: 300 },
    ]);
    guesser.guess.mockImplementation(async (type, keys) => ({
      model: 'm',
      results: keys.map((key) => ({
        key,
        categoryId: type === 'spent' ? 'food' : 'refund',
        confidence: 0.7,
      })),
    }));
    const out = await svc.lookup([
      { key: 'jaya grocer', type: 'spent' },
      { key: 'acme', type: 'spent' },
      { key: 'kopi a', type: 'spent' },
      { key: 'kopi b', type: 'spent' },
      { key: 'shopee', type: 'received' },
    ]);
    expect(cache.findFresh).toHaveBeenCalledWith(
      expect.any(Array),
      new Date('2026-10-31T00:00:00.000Z'),
    );
    expect(guesser.guess).toHaveBeenCalledTimes(2);
    expect(guesser.guess).toHaveBeenCalledWith('spent', ['kopi a', 'kopi b']);
    expect(guesser.guess).toHaveBeenCalledWith('received', ['shopee']);
    expect(out.map((r) => r.ai)).toEqual([
      { canonicalId: 'groceries', confidence: 0.9 },
      null, // cached below 0.5
      { canonicalId: 'food', confidence: 0.7 },
      { canonicalId: 'food', confidence: 0.7 },
      { canonicalId: 'refund', confidence: 0.7 },
    ]);
    expect(cache.upsert).toHaveBeenCalledWith(
      'spent',
      [
        { key: 'kopi a', canonicalId: 'food', confidenceMilli: 700 },
        { key: 'kopi b', canonicalId: 'food', confidenceMilli: 700 },
      ],
      'm',
    );
  });

  it('TC-SUG-14/15: 0.49 no chip, 0.50 chip; an unsent key is dropped and not cached', async () => {
    const { svc, cache, guesser } = setup();
    guesser.guess.mockResolvedValue({
      model: 'm',
      results: [
        { key: 'a', categoryId: 'food', confidence: 0.49 },
        { key: 'b', categoryId: 'food', confidence: 0.5 },
        { key: 'zzz', categoryId: 'food', confidence: 0.99 },
      ],
    });
    const out = await svc.lookup([
      { key: 'a', type: 'spent' },
      { key: 'b', type: 'spent' },
      { key: 'c', type: 'spent' },
    ]);
    expect(out.map((r) => r.ai)).toEqual([null, { canonicalId: 'food', confidence: 0.5 }, null]);
    const cached = cache.upsert.mock.calls[0][1].map((g) => g.key);
    expect(cached).toEqual(['a', 'b']); // missing "c" is not cached; "zzz" was never sent
  });

  it('AI failure gives no chip and never fails the request; a cache write failure is ignored', async () => {
    const { svc, cache, guesser } = setup();
    guesser.guess.mockRejectedValueOnce(new Error('boom'));
    await expect(svc.lookup([{ key: 'a', type: 'spent' }])).resolves.toHaveLength(1);
    guesser.guess.mockResolvedValueOnce(null);
    await expect(svc.lookup([{ key: 'a', type: 'spent' }])).resolves.toEqual([
      { key: 'a', type: 'spent', crowd: null, ai: null },
    ]);
    expect(cache.upsert).not.toHaveBeenCalled();
    guesser.guess.mockResolvedValueOnce({
      model: 'm',
      results: [{ key: 'a', categoryId: 'food', confidence: 0.9 }],
    });
    cache.upsert.mockRejectedValueOnce(new Error('db'));
    const out = await svc.lookup([{ key: 'a', type: 'spent' }]);
    expect(out[0].ai).toEqual({ canonicalId: 'food', confidence: 0.9 });
  });
});
