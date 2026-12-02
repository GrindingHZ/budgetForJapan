import {
  buildMessage,
  clip,
  formatRinggit,
  monthLabel,
  throttleKey,
  uniqueRecipients,
} from '../notifications.rules';

describe('notifications.rules (spec 7.5, BR-PSH-02)', () => {
  it('builds every 7.5 text with its deep-link target', () => {
    expect(
      buildMessage('friend_request_received', { fromName: 'Mei Ling', requestId: 'r1' }),
    ).toEqual({
      title: 'BoLui',
      body: 'Mei Ling wants to be friends',
      target: { type: 'friends', id: 'r1' },
    });
    expect(buildMessage('friend_request_accepted', { byName: 'Aiman', userId: 'u2' })).toEqual({
      title: 'BoLui',
      body: 'Aiman accepted your friend request',
      target: { type: 'friends', id: 'u2' },
    });
    const join = buildMessage('join_request', {
      requesterName: 'Kev',
      groupName: 'Housemates',
      groupId: 'g1',
      requestId: 'j1',
    });
    expect(join.body).toBe('Kev asked to join Housemates');
    expect(join.target).toEqual({ type: 'group', id: 'g1' });
    expect(buildMessage('join_approved', { groupName: 'Housemates', groupId: 'g1' }).body).toBe(
      'You joined Housemates',
    );
    expect(
      buildMessage('new_post', {
        authorName: 'Mei Ling',
        amount: '12.50',
        type: 'spent',
        counterpartyName: 'ZUS Coffee',
        postId: 'p1',
      }),
    ).toEqual({
      title: 'BoLui',
      body: 'Mei Ling shared a payment: RM 12.50 at ZUS Coffee',
      target: { type: 'post', id: 'p1' },
    });
    expect(
      buildMessage('new_post', {
        authorName: 'A',
        amount: '1500.00',
        type: 'received',
        counterpartyName: 'Acme',
        postId: 'p1',
      }).body,
    ).toBe('A shared a payment: RM 1,500.00 from Acme');
    expect(
      buildMessage('reaction', { reactorName: 'Aiman', othersCount: 4, postId: 'p1' }),
    ).toMatchObject({
      body: 'Aiman and 4 others reacted to your post',
      target: { type: 'post', id: 'p1' },
    });
    expect(
      buildMessage('reaction', { reactorName: 'Aiman', othersCount: 1, postId: 'p1' }).body,
    ).toBe('Aiman and 1 other reacted to your post');
    expect(
      buildMessage('reaction', { reactorName: 'Aiman', othersCount: 0, postId: 'p1' }).body,
    ).toBe('Aiman reacted to your post');
    expect(buildMessage('insight_ready', { month: '2026-11' })).toEqual({
      title: 'BoLui',
      body: 'Your November 2026 summary is ready',
      target: { type: 'insight', id: '2026-11' },
    });
    expect(() => buildMessage('nope' as never, {} as never)).toThrow();
  });

  it('formats ringgit, months and clips long names', () => {
    expect(formatRinggit('0.50')).toBe('RM 0.50');
    expect(formatRinggit('1234567.89')).toBe('RM 1,234,567.89');
    expect(formatRinggit('-3.10')).toBe('-RM 3.10');
    expect(formatRinggit('weird')).toBe('RM weird');
    expect(monthLabel('2026-01')).toBe('January 2026');
    expect(monthLabel('2026-13')).toBe('2026-13');
    expect(clip('  a   b  ')).toBe('a b');
    const long = clip('x'.repeat(100), 10);
    expect(long).toHaveLength(10);
    expect(long.endsWith('…')).toBe(true);
  });

  it('only reaction notifications are throttled, per post (TC-PSH-02)', () => {
    expect(throttleKey('reaction', { reactorName: 'a', othersCount: 0, postId: 'p9' })).toBe(
      'reaction:p9',
    );
    expect(throttleKey('join_approved', { groupName: 'g', groupId: 'g' })).toBeNull();
  });

  it('recipients are unique and exclude given users', () => {
    expect(uniqueRecipients(['a', 'b', 'a', '', 'c'], ['c'])).toEqual(['a', 'b']);
  });
});
