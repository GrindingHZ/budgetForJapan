import { encodeCursor } from '../../../common/pagination/cursor';
import { NotificationsRepository } from '../notifications.repository';
import { NotificationsService } from '../notifications.service';

describe('NotificationsService (BR-PSH-01/02, TC-PSH-01/02)', () => {
  const NOW = new Date('2026-11-30T04:00:00Z');
  let repo: jest.Mocked<NotificationsRepository>;
  let svc: NotificationsService;

  beforeEach(() => {
    repo = {
      usersWithEventOff: jest.fn().mockResolvedValue([]),
      tryTakeThrottle: jest.fn().mockResolvedValue(true),
      insertForUsers: jest.fn().mockResolvedValue(undefined),
      page: jest.fn().mockResolvedValue([]),
    } as unknown as jest.Mocked<NotificationsRepository>;
    svc = new NotificationsService(repo, { now: () => NOW });
  });

  it('stores the 7.5 text for every recipient whose toggle is on', async () => {
    repo.usersWithEventOff.mockResolvedValueOnce(['b']);
    const r = await svc.notify('join_approved', ['a', 'b', 'a'], {
      groupName: 'Housemates',
      groupId: 'g1',
    });
    expect(repo.usersWithEventOff).toHaveBeenCalledWith('join_approved', ['a', 'b']);
    expect(r).toEqual({ recipients: ['a'], stored: 1, throttled: false });
    expect(repo.insertForUsers).toHaveBeenCalledWith(
      ['a'],
      'join_approved',
      { title: 'BoLui', body: 'You joined Housemates', target: { type: 'group', id: 'g1' } },
      NOW,
    );
  });

  it('stores nothing without recipients or when all turned the event off', async () => {
    expect((await svc.notify('new_post', [], {} as never)).stored).toBe(0);
    repo.usersWithEventOff.mockResolvedValueOnce(['a']);
    const r = await svc.notify('insight_ready', ['a'], { month: '2026-10' });
    expect(r.stored).toBe(0);
    expect(repo.tryTakeThrottle).not.toHaveBeenCalled();
    expect(repo.insertForUsers).not.toHaveBeenCalled();
  });

  it('throttles reactions per post (TC-PSH-02)', async () => {
    repo.tryTakeThrottle.mockResolvedValueOnce(true).mockResolvedValueOnce(false);
    const payload = { reactorName: 'Aiman', othersCount: 0, postId: 'p1' };
    expect((await svc.notify('reaction', ['author'], payload)).stored).toBe(1);
    const second = await svc.notify('reaction', ['author'], payload);
    expect(second).toMatchObject({ stored: 0, throttled: true });
    expect(repo.tryTakeThrottle).toHaveBeenCalledWith('reaction:p1', NOW, 10 * 60_000);
    expect(repo.insertForUsers).toHaveBeenCalledTimes(1);
  });

  it('never stores raw notification text (BR-PSH-02)', async () => {
    const raw = 'You have SPENT RM 12.50 AT ZUS ref 99812';
    await svc.notify('new_post', ['f'], {
      authorName: 'Mei',
      amount: '12.50',
      type: 'spent',
      counterpartyName: 'ZUS',
      postId: 'p1',
      rawNotificationText: raw,
    } as never);
    const [, , message] = repo.insertForUsers.mock.calls[0];
    expect(message.body).toBe('Mei shared a payment: RM 12.50 at ZUS');
    expect(JSON.stringify(message)).not.toContain('99812');
  });

  it('never throws: a failing store is logged and ignored', async () => {
    repo.insertForUsers.mockRejectedValueOnce(new Error('db down'));
    await expect(
      svc.notify('join_approved', ['a'], { groupName: 'g', groupId: 'g' }),
    ).resolves.toMatchObject({ stored: 0 });
    repo.usersWithEventOff.mockRejectedValueOnce('boom');
    await expect(svc.notify('insight_ready', ['a'], { month: '2026-10' })).resolves.toEqual({
      recipients: [],
      stored: 0,
      throttled: false,
    });
  });

  it('lists the last 24 h without a cursor, then after the cursor', async () => {
    const row = {
      id: '0190a000-0000-7000-8000-000000000001',
      type: 'join_approved' as const,
      title: 'BoLui',
      body: 'You joined G',
      target_type: 'group' as const,
      target_id: 'g1',
      created_at: new Date('2026-11-30T03:00:00Z'),
      cursor_ts: '2026-11-30T03:00:00.123456Z',
    };
    repo.page.mockResolvedValueOnce([row, { ...row, target_type: null, target_id: null }]);
    const first = await svc.list('u1', undefined);
    expect(repo.page).toHaveBeenCalledWith('u1', null, new Date('2026-11-29T04:00:00Z'), 50);
    expect(first.items[0]).toEqual({
      id: row.id,
      type: 'join_approved',
      title: 'BoLui',
      body: 'You joined G',
      target: { type: 'group', id: 'g1' },
      createdAt: '2026-11-30T03:00:00.000Z',
    });
    expect(first.items[1].target).toBeNull();
    expect(first.nextCursor).toBe(encodeCursor({ t: row.cursor_ts, i: row.id }));

    const next = await svc.list('u1', first.nextCursor!, 10);
    expect(repo.page).toHaveBeenLastCalledWith(
      'u1',
      { t: row.cursor_ts, i: row.id },
      expect.any(Date),
      10,
    );
    expect(next).toEqual({ items: [], nextCursor: null });
    await expect(svc.list('u1', 'not-a-cursor')).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
  });
});
