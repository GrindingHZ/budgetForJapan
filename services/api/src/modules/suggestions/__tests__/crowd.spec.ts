import { AppConfig } from '../../../config/app-config';
import { atLeastPct, chooseVote, computeVoterHash, evaluateCrowd, voteDelta } from '../crowd.rules';
import { CrowdDirectoryRepository } from '../crowd-directory.repository';
import { CrowdDirectoryService } from '../crowd-directory.service';

const d = (s: string) => new Date(s);

describe('crowd.rules (BR-CRD-01..03)', () => {
  it('BR-CRD-03: voter hash is a keyed one-way hash', () => {
    const h = computeVoterHash('secret', 'user-1');
    expect(h).toMatch(/^[0-9a-f]{64}$/);
    expect(h).toBe(computeVoterHash('secret', 'user-1'));
    expect(h).not.toBe(computeVoterHash('other', 'user-1'));
    expect(h).not.toContain('user-1');
  });

  it('BR-CRD-01: most used canonical id, ties to the most recent', () => {
    expect(chooseVote([], 'spent')).toBeNull();
    expect(
      chooseVote(
        [
          { canonicalId: 'food', count: 2, lastPaidAt: d('2026-11-01') },
          { canonicalId: 'groceries', count: 3, lastPaidAt: d('2026-10-01') },
        ],
        'spent',
      ),
    ).toBe('groceries');
    expect(
      chooseVote(
        [
          { canonicalId: 'food', count: 2, lastPaidAt: d('2026-11-01') },
          { canonicalId: 'groceries', count: 2, lastPaidAt: d('2026-11-02') },
        ],
        'spent',
      ),
    ).toBe('groceries');
    expect(
      chooseVote(
        [
          { canonicalId: 'groceries', count: 2, lastPaidAt: d('2026-11-01') },
          { canonicalId: 'food', count: 2, lastPaidAt: d('2026-11-01') },
        ],
        'spent',
      ),
    ).toBe('food');
    // Not a default of this type, or no payments → no vote.
    expect(
      chooseVote([{ canonicalId: 'income', count: 9, lastPaidAt: d('2026-11-01') }], 'spent'),
    ).toBeNull();
    expect(
      chooseVote([{ canonicalId: 'food', count: 0, lastPaidAt: d('2026-11-01') }], 'spent'),
    ).toBeNull();
  });

  it('TC-SUG-11: 5 voters, 4 Food (80%) → picked; 4 voters → not picked', () => {
    expect(
      evaluateCrowd([
        { canonicalId: 'food', votes: 4 },
        { canonicalId: 'groceries', votes: 1 },
      ]),
    ).toEqual({ voters: 5, pickedCanonicalId: 'food', chips: [] });
    const four = evaluateCrowd([{ canonicalId: 'food', votes: 4 }]);
    expect(four.pickedCanonicalId).toBeNull();
    expect(four.chips).toEqual([{ canonicalId: 'food', votes: 4, share: 1 }]);
  });

  it('BR-CRD-02: exactly 70% picks; 69% does not; 30% chips (integer maths)', () => {
    expect(
      evaluateCrowd([
        { canonicalId: 'food', votes: 7 },
        { canonicalId: 'groceries', votes: 3 },
      ]),
    ).toMatchObject({ pickedCanonicalId: 'food', chips: [{ canonicalId: 'groceries', votes: 3 }] });
    const r = evaluateCrowd([
      { canonicalId: 'food', votes: 69 },
      { canonicalId: 'groceries', votes: 31 },
    ]);
    expect(r.pickedCanonicalId).toBeNull();
    expect(r.chips.map((c) => c.canonicalId)).toEqual(['food', 'groceries']);
    expect(
      evaluateCrowd([
        { canonicalId: 'food', votes: 5 },
        { canonicalId: 'groceries', votes: 3 },
        { canonicalId: 'shopping', votes: 2 },
      ]).chips.map((c) => c.canonicalId),
    ).toEqual(['food', 'groceries']);
    expect(evaluateCrowd([])).toEqual({ voters: 0, pickedCanonicalId: null, chips: [] });
    expect(
      evaluateCrowd([
        { canonicalId: 'b', votes: 1 },
        { canonicalId: 'a', votes: 1 },
        { canonicalId: 'c', votes: 1 },
      ]).chips.map((c) => c.canonicalId),
    ).toEqual(['a', 'b', 'c']);
    expect(atLeastPct(1, 0, 30)).toBe(false);
  });

  it('vote deltas', () => {
    expect(voteDelta('food', 'food')).toEqual({ decrement: null, increment: null });
    expect(voteDelta(null, 'food')).toEqual({ decrement: null, increment: 'food' });
    expect(voteDelta('food', 'groceries')).toEqual({ decrement: 'food', increment: 'groceries' });
    expect(voteDelta('food', null)).toEqual({ decrement: 'food', increment: null });
  });
});

describe('CrowdDirectoryService', () => {
  const repo = {
    findVoteForUpdate: jest.fn(),
    voteCandidates: jest.fn(),
    upsertVote: jest.fn(),
    deleteVote: jest.fn(),
    incrementDirectory: jest.fn(),
    decrementDirectory: jest.fn(),
    listCounts: jest.fn(),
    listVotesOf: jest.fn(),
  } as unknown as jest.Mocked<CrowdDirectoryRepository>;
  const m = {} as never;
  const ds = { transaction: jest.fn((fn: (mm: unknown) => unknown) => fn(m)) };
  const svc = new CrowdDirectoryService(
    repo,
    { crowdHashSecret: 's3cret' } as AppConfig,
    ds as never,
  );
  const hash = computeVoterHash('s3cret', 'u1');
  beforeEach(() => jest.clearAllMocks());

  it('first vote increments the directory', async () => {
    repo.findVoteForUpdate.mockResolvedValueOnce(null);
    repo.voteCandidates.mockResolvedValueOnce([
      { canonicalId: 'food', count: 3, lastPaidAt: d('2026-11-01') },
    ]);
    await expect(svc.recomputeVote('u1', 'zus coffee', 'spent', m)).resolves.toBe('food');
    expect(repo.upsertVote).toHaveBeenCalledWith(hash, 'zus coffee', 'spent', 'food', m);
    expect(repo.incrementDirectory).toHaveBeenCalledWith('zus coffee', 'spent', 'food', m);
    expect(repo.decrementDirectory).not.toHaveBeenCalled();
  });

  it('a changed vote moves one count; an unchanged vote writes nothing', async () => {
    repo.findVoteForUpdate.mockResolvedValueOnce({ canonicalId: 'food' } as never);
    repo.voteCandidates.mockResolvedValueOnce([
      { canonicalId: 'groceries', count: 3, lastPaidAt: d('2026-11-01') },
    ]);
    await svc.recomputeVote('u1', 'k', 'spent', m);
    expect(repo.decrementDirectory).toHaveBeenCalledWith('k', 'spent', 'food', m);
    expect(repo.incrementDirectory).toHaveBeenCalledWith('k', 'spent', 'groceries', m);
    jest.clearAllMocks();
    repo.findVoteForUpdate.mockResolvedValueOnce({ canonicalId: 'food' } as never);
    repo.voteCandidates.mockResolvedValueOnce([
      { canonicalId: 'food', count: 1, lastPaidAt: d('2026-11-01') },
    ]);
    await svc.recomputeVote('u1', 'k', 'spent', m);
    expect(repo.upsertVote).not.toHaveBeenCalled();
    expect(repo.incrementDirectory).not.toHaveBeenCalled();
  });

  it('no payments left removes the vote; runs its own transaction without a manager', async () => {
    repo.findVoteForUpdate.mockResolvedValueOnce({ canonicalId: 'food' } as never);
    repo.voteCandidates.mockResolvedValueOnce([]);
    await expect(svc.recomputeVote('u1', 'k', 'spent')).resolves.toBeNull();
    expect(ds.transaction).toHaveBeenCalled();
    expect(repo.deleteVote).toHaveBeenCalledWith(hash, 'k', 'spent', m);
    expect(repo.decrementDirectory).toHaveBeenCalledWith('k', 'spent', 'food', m);
    repo.findVoteForUpdate.mockResolvedValueOnce(null);
    repo.voteCandidates.mockResolvedValueOnce([]);
    await svc.recomputeVote('u1', 'k', 'spent', m);
    expect(repo.deleteVote).toHaveBeenCalledTimes(1);
  });

  it('removeAllVotes (BR-ACC-08)', async () => {
    repo.listVotesOf.mockResolvedValueOnce([
      { counterpartyKey: 'a', type: 'spent', canonicalId: 'food' },
      { counterpartyKey: 'b', type: 'received', canonicalId: 'income' },
    ] as never);
    await expect(svc.removeAllVotes('u1', m)).resolves.toBe(2);
    expect(repo.decrementDirectory).toHaveBeenCalledWith('b', 'received', 'income', m);
  });

  it('lookup evaluates each key', async () => {
    repo.listCounts.mockResolvedValueOnce([
      { key: 'zus', type: 'spent', canonicalId: 'food', votes: 5 },
      { key: 'tnb', type: 'spent', canonicalId: 'bills', votes: 2 },
    ]);
    const r = await svc.lookup([
      { key: 'zus', type: 'spent' },
      { key: 'tnb', type: 'spent' },
      { key: 'new', type: 'spent' },
    ]);
    expect(r.get('spent:zus')?.pickedCanonicalId).toBe('food');
    expect(r.get('spent:tnb')?.pickedCanonicalId).toBeNull();
    expect(r.get('spent:new')?.voters).toBe(0);
  });
});
