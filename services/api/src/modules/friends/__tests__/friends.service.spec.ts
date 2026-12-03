import { MediaService } from '../../media/media.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { AppError } from '../../../common/errors/app-error';
import { encodeCursor } from '../../../common/pagination/cursor';
import { NotificationsService } from '../../notifications/notifications.service';
import { User } from '../../users/entities/user.entity';
import { UsersService } from '../../users/users.service';
import { FriendRequest } from '../entities/friend-request.entity';
import { FriendsRepository } from '../friends.repository';
import { FriendsService } from '../friends.service';

const NOW = new Date('2026-11-30T00:00:00Z');
const DAY = 86_400_000;

const user = (id: string, name = id): User =>
  Object.assign(new User(), { id, username: id, displayName: name, status: 'active' });

const request = (over: Partial<FriendRequest> = {}): FriendRequest =>
  Object.assign(new FriendRequest(), {
    id: 'r1',
    fromUserId: 'b',
    toUserId: 'a',
    status: 'pending',
    createdAt: new Date(NOW.getTime() - DAY),
    decidedAt: null,
    ...over,
  });

describe('FriendsService (BR-FRD-01..04)', () => {
  let repo: jest.Mocked<FriendsRepository>;
  let users: jest.Mocked<UsersService>;
  let notifications: jest.Mocked<NotificationsService>;
  let svc: FriendsService;
  const a = user('a', 'Ana');
  const b = user('b', 'Ben');

  beforeEach(() => {
    repo = {
      transaction: jest.fn((fn: (m: unknown) => unknown) => fn({})),
      blockState: jest.fn().mockResolvedValue({
        callerBlockedTarget: false,
        targetBlockedCaller: false,
      }),
      findPending: jest.fn().mockResolvedValue(null),
      areFriends: jest.fn().mockResolvedValue(false),
      lastDeclinedAt: jest.fn().mockResolvedValue(null),
      countFriends: jest.fn().mockResolvedValue(0),
      insertRequest: jest.fn((from: string, to: string, now: Date) =>
        Promise.resolve(request({ id: 'new', fromUserId: from, toUserId: to, createdAt: now })),
      ),
      setStatus: jest.fn(),
      insertFriendship: jest.fn(),
      findRequestForUpdate: jest.fn(),
      deleteFriendship: jest.fn().mockResolvedValue(1),
      cancelPendingBetween: jest.fn(),
      insertBlock: jest.fn(),
      findBlock: jest.fn().mockResolvedValue(null),
      deleteBlock: jest.fn(),
      listPending: jest.fn().mockResolvedValue([]),
      listFriends: jest.fn().mockResolvedValue([]),
      listBlocks: jest.fn().mockResolvedValue([]),
      friendIds: jest.fn().mockResolvedValue(['x']),
      blockedEitherWayIds: jest.fn().mockResolvedValue(['y']),
    } as unknown as jest.Mocked<FriendsRepository>;
    users = {
      findActiveForFriendRequest: jest.fn().mockResolvedValue(b),
      findById: jest.fn((id: string) => Promise.resolve(id === 'gone' ? null : user(id))),
      toSummary: jest.fn((u: User) =>
        Promise.resolve({
          id: u.id,
          username: u.username ?? '',
          displayName: u.displayName,
          avatarUrl: null,
        }),
      ),
    } as unknown as jest.Mocked<UsersService>;
    notifications = { notify: jest.fn() } as unknown as jest.Mocked<NotificationsService>;
    svc = new FriendsService(
      repo,
      users,
      notifications,
      { now: () => NOW },
      new MediaService(new InMemoryObjectStorage()),
    );
  });

  it('sends a request and pushes "wants to be friends"', async () => {
    const dto = await svc.sendRequest(a, { username: 'ben' });
    expect(repo.insertRequest).toHaveBeenCalledWith('a', 'b', NOW, {});
    expect(dto).toMatchObject({
      id: 'new',
      direction: 'out',
      status: 'pending',
      user: { id: 'b' },
    });
    expect(dto.expiresAt).toBe(new Date(NOW.getTime() + 30 * DAY).toISOString());
    expect(notifications.notify).toHaveBeenCalledWith('friend_request_received', ['b'], {
      fromName: 'Ana',
      requestId: 'new',
    });
  });

  it('needs exactly one of username / friendCode; unknown users are 404', async () => {
    await expect(svc.sendRequest(a, {})).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(svc.sendRequest(a, { username: 'x', friendCode: 'y' })).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    users.findActiveForFriendRequest.mockResolvedValueOnce(null);
    await expect(svc.sendRequest(a, { friendCode: 'ZZ' })).rejects.toMatchObject({
      code: 'NOT_FOUND',
    });
  });

  it('turns a mutual request into a friendship (BR-FRD-02)', async () => {
    repo.findPending.mockImplementation((from: string) =>
      Promise.resolve(from === 'b' ? request() : null),
    );
    const dto = await svc.sendRequest(a, { username: 'ben' });
    expect(dto).toMatchObject({ status: 'accepted', direction: 'in' });
    expect(repo.setStatus).toHaveBeenCalledWith('r1', 'accepted', NOW, {});
    expect(repo.insertFriendship).toHaveBeenCalledWith('a', 'b', NOW, {});
    expect(notifications.notify).toHaveBeenCalledWith('friend_request_accepted', ['b'], {
      byName: 'Ana',
      userId: 'a',
    });
  });

  it('marks a stale pending request expired and allows a new one', async () => {
    repo.findPending.mockImplementation((from: string) =>
      Promise.resolve(
        from === 'a' ? request({ createdAt: new Date(NOW.getTime() - 31 * DAY) }) : null,
      ),
    );
    await svc.sendRequest(a, { username: 'ben' });
    expect(repo.setStatus).toHaveBeenCalledWith('r1', 'expired', NOW, {});
    expect(repo.insertRequest).toHaveBeenCalled();
  });

  it('refuses per the rules and maps a racing duplicate to REQUEST_EXISTS', async () => {
    repo.blockState.mockResolvedValueOnce({
      callerBlockedTarget: true,
      targetBlockedCaller: false,
    });
    await expect(svc.sendRequest(a, { username: 'ben' })).rejects.toMatchObject({
      code: 'BLOCKED',
    });
    repo.insertRequest.mockRejectedValueOnce({ code: '23505' });
    await expect(svc.sendRequest(a, { username: 'ben' })).rejects.toMatchObject({
      code: 'REQUEST_EXISTS',
    });
    repo.insertRequest.mockRejectedValueOnce(new Error('db'));
    await expect(svc.sendRequest(a, { username: 'ben' })).rejects.toThrow('db');
  });

  it('accepts a received request; others get 404; expired → 410 (committed)', async () => {
    repo.findRequestForUpdate.mockResolvedValueOnce(request());
    const dto = await svc.accept(a, 'r1');
    expect(dto).toMatchObject({ status: 'accepted', user: { id: 'b' } });
    expect(repo.insertFriendship).toHaveBeenCalledWith('b', 'a', NOW, {});
    expect(notifications.notify).toHaveBeenCalledWith('friend_request_accepted', ['b'], {
      byName: 'Ana',
      userId: 'a',
    });

    repo.findRequestForUpdate.mockResolvedValueOnce(request({ toUserId: 'z' }));
    await expect(svc.accept(a, 'r1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.findRequestForUpdate.mockResolvedValueOnce(request({ status: 'declined' }));
    await expect(svc.accept(a, 'r1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.findRequestForUpdate.mockResolvedValueOnce(
      request({ createdAt: new Date(NOW.getTime() - 30 * DAY) }),
    );
    await expect(svc.accept(a, 'r1')).rejects.toMatchObject({ code: 'REQUEST_EXPIRED' });
    expect(repo.setStatus).toHaveBeenCalledWith('r1', 'expired', NOW, {});
    repo.findRequestForUpdate.mockResolvedValueOnce(request({ status: 'expired' }));
    await expect(svc.accept(a, 'r1')).rejects.toMatchObject({ code: 'REQUEST_EXPIRED' });
    repo.findRequestForUpdate.mockResolvedValueOnce(request());
    repo.countFriends.mockResolvedValueOnce(500);
    await expect(svc.accept(a, 'r1')).rejects.toMatchObject({ code: 'FRIEND_LIMIT_REACHED' });
  });

  it('declines silently and cancels own requests', async () => {
    repo.findRequestForUpdate.mockResolvedValueOnce(request());
    expect((await svc.decline(a, 'r1')).status).toBe('declined');
    expect(notifications.notify).not.toHaveBeenCalled();
    repo.findRequestForUpdate.mockResolvedValueOnce(request({ fromUserId: 'a', toUserId: 'b' }));
    await svc.cancel(a, 'r1');
    expect(repo.setStatus).toHaveBeenLastCalledWith('r1', 'cancelled', NOW, {});
    repo.findRequestForUpdate.mockResolvedValueOnce(request());
    await expect(svc.cancel(a, 'r1')).rejects.toBeInstanceOf(AppError);
  });

  it('a request of a vanished user still renders', async () => {
    repo.findRequestForUpdate.mockResolvedValueOnce(request({ fromUserId: 'gone' }));
    expect((await svc.decline(a, 'r1')).user).toEqual({
      id: 'gone',
      username: '',
      displayName: '',
      avatarUrl: null,
    });
  });

  it('lists requests, friends and blocks with cursors', async () => {
    const row = {
      id: '0193f6b2-aaaa-7000-8000-000000000001',
      status: 'pending' as const,
      created_at: NOW,
      cursor_ts: '2026-11-30T00:00:00.000001Z',
      user_id: 'b',
      username: null,
      display_name: 'Ben',
      avatar_key: null,
    };
    repo.listPending.mockResolvedValueOnce([row, { ...row, id: 'x' }]);
    const page = await svc.listRequests('a', 'in', undefined, 1);
    expect(page.items).toEqual([
      expect.objectContaining({
        id: row.id,
        user: { id: 'b', username: '', displayName: 'Ben', avatarUrl: null },
      }),
    ]);
    expect(page.nextCursor).not.toBeNull();
    expect(repo.listPending).toHaveBeenCalledWith(
      'a',
      'in',
      new Date(NOW.getTime() - 30 * DAY),
      null,
      2,
    );
    await svc.listRequests('a', 'out', page.nextCursor ?? undefined);
    expect(repo.listPending).toHaveBeenLastCalledWith(
      'a',
      'out',
      expect.any(Date),
      { t: row.cursor_ts, i: row.id },
      21,
    );

    repo.listFriends.mockResolvedValueOnce([
      {
        user_id: 'b',
        username: 'ben',
        display_name: 'Ben',
        avatar_key: 'avatars/b/1.jpg',
        since: NOW,
      },
    ]);
    expect((await svc.listFriends('a', undefined)).items).toEqual([
      {
        user: {
          id: 'b',
          username: 'ben',
          displayName: 'Ben',
          avatarUrl: expect.stringContaining('avatars/b/1.jpg'),
        },
        since: NOW.toISOString(),
      },
    ]);
    const cursor = encodeCursor({ n: 'Ben', i: row.id });
    await svc.listFriends('a', cursor, 5);
    expect(repo.listFriends).toHaveBeenLastCalledWith('a', { n: 'Ben', i: row.id }, 6);
    await expect(svc.listFriends('a', encodeCursor({ n: 1 }))).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });

    repo.listBlocks.mockResolvedValueOnce([
      {
        user_id: 'b',
        username: 'ben',
        display_name: 'Ben',
        avatar_key: null,
        blocked_at: NOW,
        cursor_ts: 'x',
      },
    ]);
    expect((await svc.listBlocks('a', undefined)).items[0].blockedAt).toBe(NOW.toISOString());
  });

  it('BR-FRD-04: block removes the friendship and pending requests; unblock / remove friend', async () => {
    const dto = await svc.block(a, 'b');
    expect(repo.insertBlock).toHaveBeenCalledWith('a', 'b', NOW, {});
    expect(repo.deleteFriendship).toHaveBeenCalledWith('a', 'b', {});
    expect(repo.cancelPendingBetween).toHaveBeenCalledWith('a', 'b', NOW, {});
    expect(dto).toEqual({
      user: { id: 'b', username: 'b', displayName: 'b', avatarUrl: null },
      blockedAt: NOW.toISOString(),
    });
    await expect(svc.block(a, 'a')).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    await expect(svc.block(a, 'gone')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    await svc.unblock('a', 'b');
    expect(repo.deleteBlock).toHaveBeenCalledWith('a', 'b');
    await svc.removeFriend('a', 'b');
    expect(repo.deleteFriendship).toHaveBeenLastCalledWith('a', 'b');
  });

  it('exports areFriends, isBlockedEitherWay, friendIds, blockedEitherWayIds', async () => {
    repo.areFriends.mockResolvedValueOnce(true);
    await expect(svc.areFriends('a', 'b')).resolves.toBe(true);
    await expect(svc.isBlockedEitherWay('a', 'b')).resolves.toBe(false);
    repo.blockState.mockResolvedValueOnce({
      callerBlockedTarget: false,
      targetBlockedCaller: true,
    });
    await expect(svc.isBlockedEitherWay('a', 'b')).resolves.toBe(true);
    await expect(svc.friendIds('a')).resolves.toEqual(['x']);
    await expect(svc.blockedEitherWayIds('a')).resolves.toEqual(['y']);
  });
});
