import {
  audienceProblem,
  emptyReactionCounts,
  normalizeAudience,
  normalizeCaption,
  othersCount,
  postablePaymentProblem,
  reactionChange,
  reactionCounts,
  sameCreateRequest,
  snapshotOf,
  liveSince,
  POST_VISIBLE_HOURS,
  visibleUntil,
} from '../posts.rules';

describe('posts.rules (BR-PST, BR-REA)', () => {
  it('posts are live for 24 hours: liveSince and visibleUntil', () => {
    const t = new Date('2026-12-01T10:00:00.000Z');
    expect(POST_VISIBLE_HOURS).toBe(24);
    expect(liveSince(t)).toEqual(new Date('2026-11-30T10:00:00.000Z'));
    expect(visibleUntil(t)).toEqual(new Date('2026-12-02T10:00:00.000Z'));
  });

  it('BR-PST-02/05: the snapshot copies amount, shop, category and the MYT date only', () => {
    const snap = snapshotOf(
      {
        amount: '12.50',
        currency: 'MYR',
        type: 'spent',
        counterpartyName: 'ZUS',
        paidAt: new Date('2026-11-30T16:30:00Z'),
      },
      { name: 'Food & Dining', colorHex: '#E5483B', canonicalId: 'food' },
    );
    expect(snap).toEqual({
      amount: '12.50',
      currency: 'MYR',
      type: 'spent',
      counterpartyName: 'ZUS',
      categoryName: 'Food & Dining',
      categoryCanonicalId: 'food',
      colorHex: '#E5483B',
      paidOn: '2026-12-01',
    });
    expect(
      snapshotOf(
        {
          amount: '1.00',
          currency: 'MYR',
          type: 'received',
          counterpartyName: 'A',
          paidAt: new Date('2026-01-01T00:00:00Z'),
        },
        null,
      ),
    ).toMatchObject({
      categoryName: null,
      categoryCanonicalId: null,
      colorHex: null,
      paidOn: '2026-01-01',
    });
  });

  it('captions, audiences and own transfers', () => {
    expect(normalizeCaption('  hi ')).toBe('hi');
    expect(normalizeCaption('   ')).toBeNull();
    expect(normalizeCaption(undefined)).toBeNull();
    expect(normalizeCaption(null)).toBeNull();
    expect(audienceProblem({ friends: false, groupIds: [] })).not.toBeNull();
    expect(audienceProblem({ friends: true, groupIds: [] })).toBeNull();
    expect(audienceProblem({ friends: false, groupIds: ['g'] })).toBeNull();
    expect(normalizeAudience({ friends: true, groupIds: ['B', 'a', 'b'] })).toEqual({
      friends: true,
      groupIds: ['a', 'b'],
    });
    expect(postablePaymentProblem({ ownTransfer: true })).toBe('own_transfer');
    expect(postablePaymentProblem({ ownTransfer: false })).toBeNull();
  });

  it('TR-API-02: a repeated create is the same when every field matches', () => {
    const base = {
      paymentId: 'P',
      caption: 'c',
      photoKey: null,
      audience: { friends: true, groupIds: ['g2', 'g1'] },
    };
    expect(
      sameCreateRequest(base, {
        ...base,
        paymentId: 'p',
        audience: { friends: true, groupIds: ['g1', 'g2'] },
      }),
    ).toBe(true);
    expect(sameCreateRequest(base, { ...base, caption: 'd' })).toBe(false);
    expect(sameCreateRequest(base, { ...base, photoKey: 'k' })).toBe(false);
    expect(
      sameCreateRequest(base, { ...base, audience: { friends: false, groupIds: ['g1', 'g2'] } }),
    ).toBe(false);
    expect(sameCreateRequest({ ...base, paymentId: null }, base)).toBe(false);
  });

  it('BR-REA-01/02: one reaction per viewer; counts per kind', () => {
    expect(reactionChange(null, 'like')).toBe('added');
    expect(reactionChange('like', 'wow')).toBe('replaced');
    expect(reactionChange('like', 'like')).toBe('unchanged');
    expect(emptyReactionCounts()).toEqual({ like: 0, wow: 0, same: 0, ouch: 0, smart: 0 });
    expect(
      reactionCounts([
        { kind: 'like', n: '2' },
        { kind: 'smart', n: 1 },
        { kind: 'bogus', n: 9 },
      ]),
    ).toEqual({ like: 2, wow: 0, same: 0, ouch: 0, smart: 1 });
    expect(othersCount(['a', 'b', 'c', 'author', 'b'], 'a', 'author')).toBe(2);
  });
});
