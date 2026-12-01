import {
  isLeaderboardTab,
  LEADERBOARD_TABS,
  leaderboardTabs,
  MemberTotal,
  rankMembers,
  rankOf,
} from '../leaderboard.rules';

const m = (userId: string, displayName: string, total: string, ranked = true): MemberTotal => ({
  userId,
  username: userId,
  displayName,
  total,
  ranked,
});

describe('leaderboard.rules (BR-LB-03..05)', () => {
  it('TC-LB-01: totals 100, 100, 250 → ranks 1, 1, 3; ties by display name', () => {
    const out = rankMembers([
      m('z', 'Zed', '100.00'),
      m('c', 'Carl', '250'),
      m('a', 'amy', '100.0'),
    ]);
    expect(out.map((e) => [e.displayName, e.rank, e.total])).toEqual([
      ['amy', 1, '100.00'],
      ['Zed', 1, '100.00'],
      ['Carl', 3, '250.00'],
    ]);
  });

  it('TC-LB-02 / BR-LB-04: members without payments follow, unranked, by name', () => {
    const out = rankMembers([
      m('b', 'Bea', '0', false),
      m('a', 'Al', '0', false),
      m('c', 'Cy', '0.00'),
    ]);
    expect(out.map((e) => [e.displayName, e.rank])).toEqual([
      ['Cy', 1],
      ['Al', null],
      ['Bea', null],
    ]);
    expect(rankOf(out, 'c')).toBe(1);
    expect(rankOf(out, 'a')).toBeNull();
    expect(rankOf(out, 'nobody')).toBeNull();
  });

  it('ranks skip after ties of more than two; same names fall back to id', () => {
    const out = rankMembers([
      m('d', 'D', '5.00'),
      m('b', 'Same', '1.00'),
      m('a', 'Same', '1.00'),
      m('c', 'C', '1.00'),
    ]);
    expect(out.map((e) => [e.userId, e.rank])).toEqual([
      ['c', 1],
      ['a', 1],
      ['b', 1],
      ['d', 4],
    ]);
  });

  it('BR-LB-05: Total then the 10 default Spent categories except Savings', () => {
    expect(LEADERBOARD_TABS).toHaveLength(11);
    expect(isLeaderboardTab('food')).toBe(true);
    expect(isLeaderboardTab('savings')).toBe(false);
    const tabs = leaderboardTabs();
    expect(tabs[0]).toEqual({ id: 'total', name: 'Total', colorHex: null });
    expect(tabs.find((t) => t.id === 'transfer_out')).toMatchObject({ name: 'Transfer to people' });
    expect(tabs.find((t) => t.id === 'food')?.colorHex).toBe('#E5483B');
  });
});
