import {
  clampUpdatedAt,
  decideLww,
  formatCursor,
  mergeChanges,
  needsFullResync,
  parseCursor,
  planTargetProblems,
} from '../sync.rules';

const t = (s: string) => new Date(s);

describe('sync.rules', () => {
  it('TR-SYN-10: last write wins with deviceId tiebreak (TC-SYN-03, TC-SYN-04)', () => {
    const stored = { clientUpdatedAt: t('2026-11-30T05:02:00Z'), deviceId: 'b' };
    expect(decideLww(null, { updatedAt: t('2026-11-30T05:00:00Z'), deviceId: 'a' })).toBe('insert');
    expect(decideLww(stored, { updatedAt: t('2026-11-30T05:03:00Z'), deviceId: 'a' })).toBe(
      'apply',
    );
    expect(decideLww(stored, { updatedAt: t('2026-11-30T05:01:00Z'), deviceId: 'z' })).toBe(
      'stale',
    );
    expect(decideLww(stored, { updatedAt: t('2026-11-30T05:02:00Z'), deviceId: 'c' })).toBe(
      'apply',
    );
    expect(decideLww(stored, { updatedAt: t('2026-11-30T05:02:00Z'), deviceId: 'a' })).toBe(
      'stale',
    );
    // TC-SYN-02: the very same change again.
    expect(decideLww(stored, { updatedAt: t('2026-11-30T05:02:00Z'), deviceId: 'b' })).toBe('same');
  });

  it('TR-SYN-11 / TC-SYN-05: clamps more than 5 minutes ahead', () => {
    const now = t('2026-11-30T00:00:00Z');
    expect(clampUpdatedAt(t('2026-11-30T01:00:00Z'), now)).toEqual(now);
    expect(clampUpdatedAt(t('2026-11-30T00:05:00Z'), now)).toEqual(t('2026-11-30T00:05:00Z'));
    expect(clampUpdatedAt(t('2026-11-29T00:00:00Z'), now)).toEqual(t('2026-11-29T00:00:00Z'));
  });

  it('cursors', () => {
    expect(parseCursor(undefined)).toEqual({ seq: 0n, ack: 0n });
    expect(parseCursor('')).toEqual({ seq: 0n, ack: 0n });
    expect(parseCursor('42')).toEqual({ seq: 42n, ack: 0n });
    expect(parseCursor('42.99')).toEqual({ seq: 42n, ack: 99n });
    expect(() => parseCursor('-1')).toThrow();
    expect(formatCursor(5n, null)).toBe('5');
    expect(formatCursor(5n, 10n)).toBe('5.10');
    expect(formatCursor(10n, 10n)).toBe('10');
  });

  it('TR-SYN-06 / TC-SYN-11: full re-pull only for cursors older than the purge', () => {
    expect(needsFullResync({ seq: 5n, ack: 0n }, 10n)).toBe(true);
    expect(needsFullResync({ seq: 0n, ack: 0n }, 10n)).toBe(false);
    expect(needsFullResync({ seq: 10n, ack: 0n }, 10n)).toBe(false);
    expect(needsFullResync({ seq: 5n, ack: 10n }, 10n)).toBe(false);
    expect(needsFullResync({ seq: 5n, ack: 10n }, 20n)).toBe(true);
    expect(needsFullResync({ seq: 5n, ack: 0n }, null)).toBe(false);
  });

  it('TR-SYN-13: merges per-entity lists by change_seq', () => {
    const r = mergeChanges(
      [[{ changeSeq: '1' }, { changeSeq: '10' }], [{ changeSeq: '2' }, { changeSeq: '3' }], []],
      3,
    );
    expect(r).toEqual({
      items: [{ changeSeq: '1' }, { changeSeq: '2' }, { changeSeq: '3' }],
      hasMore: true,
    });
    expect(mergeChanges([[{ changeSeq: '9' }], [{ changeSeq: '9' }]], 5).hasMore).toBe(false);
  });

  it('BR-BUD-07 plan targets', () => {
    expect(planTargetProblems({ needsPct: 50, wantsPct: 30, savingsPct: 20 })).toEqual([]);
    expect(planTargetProblems({ needsPct: 50, wantsPct: 30, savingsPct: 30 })).toEqual([
      'The three parts must add up to 100%.',
    ]);
    expect(planTargetProblems({ needsPct: 100.5, wantsPct: -0.5, savingsPct: 0 })).toHaveLength(1);
  });
});
