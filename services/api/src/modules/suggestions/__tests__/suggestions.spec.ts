import { CrowdResult } from '../crowd.rules';
import { CrowdDirectoryService } from '../crowd-directory.service';
import { crowdView, dedupeItems, isCounterpartyKey } from '../suggestions.rules';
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

  it('crowd view', () => {
    const chips: CrowdResult = {
      voters: 4,
      pickedCanonicalId: null,
      chips: [{ canonicalId: 'food', votes: 4, share: 1 }],
    };
    expect(crowdView(chips)).toEqual({
      pickedCanonicalId: null,
      voters: 4,
      chips: [{ canonicalId: 'food', share: 1 }],
    });
    expect(crowdView({ voters: 0, pickedCanonicalId: null, chips: [] })).toBeNull();
    expect(crowdView(undefined)).toBeNull();
  });
});

describe('SuggestionsService.lookup (BR-CRD-02)', () => {
  it('TC-SUG-11: crowd answers per distinct key and type, request order', async () => {
    const crowd = {
      lookup: jest.fn(
        async () =>
          new Map<string, CrowdResult>([
            ['spent:zus coffee', { voters: 5, pickedCanonicalId: 'food', chips: [] }],
          ]),
      ),
    } as unknown as CrowdDirectoryService;
    const out = await new SuggestionsService(crowd).lookup([
      { key: 'zus coffee', type: 'spent' },
      { key: 'tealive', type: 'spent' },
      { key: 'zus coffee', type: 'spent' },
    ]);
    expect(out).toEqual([
      {
        key: 'zus coffee',
        type: 'spent',
        crowd: { pickedCanonicalId: 'food', voters: 5, chips: [] },
      },
      { key: 'tealive', type: 'spent', crowd: null },
    ]);
  });
});
