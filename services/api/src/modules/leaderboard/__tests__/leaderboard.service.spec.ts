import { MediaService } from '../../media/media.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { GroupsService } from '../../groups/groups.service';
import { LeaderboardRepository } from '../leaderboard.repository';
import { LeaderboardService } from '../leaderboard.service';

describe('LeaderboardService (section 8, spec 13.7)', () => {
  const NOW = new Date('2026-11-15T04:00:00Z');
  let repo: jest.Mocked<LeaderboardRepository>;
  let groups: jest.Mocked<GroupsService>;
  let svc: LeaderboardService;

  beforeEach(() => {
    repo = {
      monthlyTotals: jest.fn().mockResolvedValue([
        {
          id: 'a',
          username: 'amy',
          display_name: 'Amy',
          avatar_key: null,
          ranked: true,
          total: '100.00',
        },
        {
          id: 'b',
          username: null,
          display_name: 'Bob',
          avatar_key: null,
          ranked: true,
          total: '50.5',
        },
        {
          id: 'c',
          username: 'cy',
          display_name: 'Cy',
          avatar_key: null,
          ranked: false,
          total: '0',
        },
      ]),
    } as unknown as jest.Mocked<LeaderboardRepository>;
    groups = {
      groupForMember: jest.fn().mockResolvedValue({ id: 'g1', name: 'Crew' }),
      groupsOf: jest.fn().mockResolvedValue([
        { id: 'g1', name: 'Crew' },
        { id: 'g2', name: 'Two' },
      ]),
    } as unknown as jest.Mocked<GroupsService>;
    svc = new LeaderboardService(
      repo,
      groups,
      { now: () => NOW },
      new MediaService(new InMemoryObjectStorage()),
    );
  });

  it('defaults to the current MYT month and Total; uses MYT bounds', async () => {
    const lb = await svc.get('a', 'g1');
    expect(lb).toMatchObject({
      month: '2026-11',
      isCurrentMonth: true,
      tab: 'total',
      groupName: 'Crew',
    });
    expect(repo.monthlyTotals).toHaveBeenCalledWith(
      'g1',
      new Date('2026-10-31T16:00:00.000Z'),
      new Date('2026-11-30T16:00:00.000Z'),
      'total',
    );
    expect(lb.entries.map((e) => [e.user.displayName, e.rank, e.total, e.isMe])).toEqual([
      ['Bob', 1, '50.50', false],
      ['Amy', 2, '100.00', true],
      ['Cy', null, '0.00', false],
    ]);
    expect(lb.entries[0].user.username).toBe('');
    expect(lb.tabs).toHaveLength(7);
  });

  it('validates month and tab; past months are not current', async () => {
    await expect(svc.get('a', 'g1', '2026-13')).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    await expect(svc.get('a', 'g1', '2026-10', 'savings')).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    const past = await svc.get('a', 'g1', '2026-10', 'food');
    expect(past).toMatchObject({ isCurrentMonth: false, tab: 'food' });
    groups.groupForMember.mockRejectedValueOnce(
      Object.assign(new Error('nf'), { code: 'NOT_FOUND' }),
    );
    await expect(svc.get('x', 'g1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });

  it('ranksForUser: Total-tab rank in every group (insights F10)', async () => {
    repo.monthlyTotals
      .mockResolvedValueOnce([
        {
          id: 'a',
          username: 'amy',
          display_name: 'Amy',
          avatar_key: null,
          ranked: true,
          total: '10.00',
        },
        {
          id: 'b',
          username: 'bob',
          display_name: 'Bob',
          avatar_key: null,
          ranked: true,
          total: '5.00',
        },
      ])
      .mockResolvedValueOnce([
        {
          id: 'a',
          username: 'amy',
          display_name: 'Amy',
          avatar_key: null,
          ranked: false,
          total: '0',
        },
      ]);
    expect(await svc.ranksForUser('a', '2026-10')).toEqual([
      { groupId: 'g1', groupName: 'Crew', rank: 2, memberCount: 2 },
      { groupId: 'g2', groupName: 'Two', rank: null, memberCount: 1 },
    ]);
  });
});
