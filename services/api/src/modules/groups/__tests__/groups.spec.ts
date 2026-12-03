import { MediaService } from '../../media/media.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { NotificationsService } from '../../notifications/notifications.service';
import { User } from '../../users/entities/user.entity';
import { Group } from '../entities/group.entity';
import { JoinRequest } from '../entities/join-request.entity';
import {
  afterLeave,
  approvalProblem,
  generateGroupCode,
  GROUP_CODE_PATTERN,
  isJoinRequestExpired,
  joinRequestExpiresAt,
  normalizeGroupCode,
  normalizeGroupName,
  pickNextOwner,
  removalKind,
  removedNoticeText,
} from '../groups.rules';
import { GroupsRepository } from '../groups.repository';
import { GroupsService } from '../groups.service';

const NOW = new Date('2026-11-30T00:00:00Z');
const DAY = 86_400_000;

describe('groups.rules (BR-GRP-01..05)', () => {
  it('group codes use the safe alphabet', () => {
    let i = 0;
    const code = generateGroupCode((n) => (i++ * 7) % n);
    expect(code).toMatch(GROUP_CODE_PATTERN);
    expect(generateGroupCode(() => 0)).toBe('GRP-AAAA');
    expect(code).not.toMatch(/[01OI]/);
  });

  it('the member who joined earliest becomes owner', () => {
    const m = [
      { userId: 'owner', joinedAt: new Date('2026-01-01') },
      { userId: 'b', joinedAt: new Date('2026-03-01') },
      { userId: 'a', joinedAt: new Date('2026-02-01') },
      { userId: 'c', joinedAt: new Date('2026-02-01') },
    ];
    expect(pickNextOwner(m, 'owner')).toBe('a');
    expect(pickNextOwner([{ userId: 'owner', joinedAt: new Date() }], 'owner')).toBeNull();
  });

  it('names are 1–40 characters; codes are normalised', () => {
    expect(normalizeGroupName('  YTL   Hack  ')).toBe('YTL Hack');
    expect(normalizeGroupName('   ')).toBeNull();
    expect(normalizeGroupName('x'.repeat(41))).toBeNull();
    expect(normalizeGroupName('x'.repeat(40))).toHaveLength(40);
    expect(normalizeGroupCode(' grp-7kq2 ')).toBe('GRP-7KQ2');
    expect(normalizeGroupCode('7KQ2')).toBe('GRP-7KQ2');
    expect(normalizeGroupCode('GRP-0000')).toBeNull();
    expect(normalizeGroupCode('nonsense')).toBeNull();
  });

  it('BR-GRP-03: join requests expire after 7 days; approval limits in order', () => {
    expect(joinRequestExpiresAt(NOW).getTime() - NOW.getTime()).toBe(7 * DAY);
    expect(isJoinRequestExpired(joinRequestExpiresAt(NOW), new Date(NOW.getTime() + 8 * DAY))).toBe(
      true,
    );
    expect(isJoinRequestExpired(joinRequestExpiresAt(NOW), NOW)).toBe(false);
    const ok = { expired: false, alreadyMember: false, memberCount: 9, requesterGroupCount: 4 };
    expect(approvalProblem(ok)).toBeNull();
    expect(approvalProblem({ ...ok, expired: true, memberCount: 10 })).toBe('REQUEST_EXPIRED');
    expect(approvalProblem({ ...ok, alreadyMember: true })).toBe('ALREADY_MEMBER');
    expect(approvalProblem({ ...ok, memberCount: 10 })).toBe('GROUP_FULL');
    expect(approvalProblem({ ...ok, requesterGroupCount: 5 })).toBe('GROUP_LIMIT_REACHED');
  });

  it('BR-GRP-04: leave / remove / forbidden and what happens after a leave', () => {
    expect(removalKind('u', 'o', 'u')).toBe('leave');
    expect(removalKind('o', 'o', 'u')).toBe('remove');
    expect(removalKind('u', 'o', 'v')).toBe('forbidden');
    const m = [
      { userId: 'o', joinedAt: new Date('2026-01-01') },
      { userId: 'a', joinedAt: new Date('2026-02-01') },
    ];
    expect(afterLeave(m, 'o', 'o')).toEqual({ deleteGroup: false, newOwnerId: 'a' });
    expect(afterLeave(m, 'a', 'o')).toEqual({ deleteGroup: false, newOwnerId: null });
    expect(afterLeave([m[0]], 'o', 'o')).toEqual({ deleteGroup: true, newOwnerId: null });
    expect(removedNoticeText('Kopi')).toBe('You were removed from Kopi');
  });
});

describe('GroupsService', () => {
  let repo: jest.Mocked<GroupsRepository>;
  let notifications: jest.Mocked<NotificationsService>;
  let svc: GroupsService;
  const owner = Object.assign(new User(), { id: 'o', username: 'own', displayName: 'Owner' });
  const kev = Object.assign(new User(), { id: 'k', username: 'kev', displayName: 'Kev' });
  const group = (over: Partial<Group> = {}): Group =>
    Object.assign(new Group(), {
      id: 'g1',
      name: 'Housemates',
      ownerId: 'o',
      code: 'GRP-7KQ2',
      codeCreatedAt: NOW,
      createdAt: NOW,
      ...over,
    });
  const jr = (over: Partial<JoinRequest> = {}): JoinRequest =>
    Object.assign(new JoinRequest(), {
      id: 'j1',
      groupId: 'g1',
      userId: 'k',
      status: 'pending',
      createdAt: NOW,
      expiresAt: new Date(NOW.getTime() + 7 * DAY),
      decidedAt: null,
      ...over,
    });

  beforeEach(() => {
    repo = {
      transaction: jest.fn((fn: (m: unknown) => unknown) => fn({})),
      lockUser: jest.fn(),
      countMemberships: jest.fn().mockResolvedValue(0),
      codeExists: jest.fn().mockResolvedValue(false),
      insertGroup: jest.fn((v: Partial<Group>) => Promise.resolve(group(v))),
      insertMember: jest.fn(),
      findGroup: jest.fn(() => Promise.resolve(group())),
      findGroupForUpdate: jest.fn(() => Promise.resolve(group())),
      isMember: jest.fn().mockResolvedValue(true),
      listMembersWithProfile: jest
        .fn()
        .mockResolvedValue([
          { user_id: 'o', username: 'own', display_name: 'Owner', joined_at: NOW },
        ]),
      countPendingJoinRequests: jest.fn().mockResolvedValue(2),
      updateGroup: jest.fn(),
      listForUser: jest.fn().mockResolvedValue([
        {
          id: 'g1',
          name: 'Housemates',
          code: 'GRP-7KQ2',
          owner_id: 'o',
          member_count: '3',
          joined_at: NOW,
        },
      ]),
      listMembers: jest.fn().mockResolvedValue([
        { userId: 'o', joinedAt: new Date('2026-01-01') },
        { userId: 'k', joinedAt: new Date('2026-02-01') },
      ]),
      deleteMember: jest.fn(),
      insertRemovedNotice: jest.fn(),
      deleteGroup: jest.fn(),
      setOwner: jest.fn(),
      takeRemovedNotices: jest.fn().mockResolvedValue([]),
      findByCode: jest.fn().mockResolvedValue(group()),
      findPendingJoin: jest.fn().mockResolvedValue(null),
      setJoinStatus: jest.fn(),
      insertJoinRequest: jest.fn((v: Partial<JoinRequest>) => Promise.resolve(jr(v))),
      listPendingJoinRequests: jest.fn().mockResolvedValue([]),
      findJoinRequestForUpdate: jest.fn(() => Promise.resolve(jr())),
      countMembers: jest.fn().mockResolvedValue(3),
      findProfile: jest
        .fn()
        .mockResolvedValue({ user_id: 'k', username: 'kev', display_name: 'Kev', joined_at: NOW }),
      listOwnedForUpdate: jest.fn(),
      memberGroupIds: jest.fn().mockResolvedValue(['g1']),
      memberIds: jest.fn().mockResolvedValue(['o', 'k']),
    } as unknown as jest.Mocked<GroupsRepository>;
    notifications = { notify: jest.fn() } as unknown as jest.Mocked<NotificationsService>;
    svc = new GroupsService(
      repo,
      notifications,
      { now: () => NOW },
      new MediaService(new InMemoryObjectStorage()),
    );
  });

  it('creates a group with the creator as owner and member (BR-GRP-01/02)', async () => {
    const dto = await svc.create(owner, '  Housemates ');
    expect(repo.insertGroup).toHaveBeenCalledWith(
      expect.objectContaining({
        name: 'Housemates',
        ownerId: 'o',
        code: expect.stringMatching(GROUP_CODE_PATTERN),
      }),
      {},
    );
    expect(repo.insertMember).toHaveBeenCalledWith('g1', 'o', NOW, {});
    expect(dto).toMatchObject({
      isOwner: true,
      memberCount: 1,
      pendingRequestCount: 2,
      maxMembers: 10,
    });
    await expect(svc.create(owner, ' ')).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
    repo.countMemberships.mockResolvedValueOnce(5);
    await expect(svc.create(owner, 'Six')).rejects.toMatchObject({ code: 'GROUP_LIMIT_REACHED' });
  });

  it('retries on a code collision and gives up on other errors', async () => {
    repo.insertGroup.mockRejectedValueOnce({ code: '23505' });
    await svc.create(owner, 'G');
    expect(repo.insertGroup).toHaveBeenCalledTimes(2);
    repo.insertGroup.mockRejectedValueOnce(new Error('db'));
    await expect(svc.create(owner, 'G')).rejects.toThrow('db');
    repo.codeExists.mockResolvedValue(true);
    await expect(svc.create(owner, 'G')).rejects.toThrow('free group code');
  });

  it('lists, gets (members only), renames and makes a new code (owner only)', async () => {
    expect((await svc.listMine('o')).items[0]).toMatchObject({ isOwner: true, memberCount: 3 });
    expect(await svc.groupsOf('o')).toEqual([{ id: 'g1', name: 'Housemates' }]);
    repo.isMember.mockResolvedValueOnce(false);
    await expect(svc.get('x', 'g1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.findGroup.mockResolvedValueOnce(null);
    await expect(svc.groupForMember('g1', 'o')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    const asMember = await svc.get('k', 'g1');
    expect(asMember).toMatchObject({ isOwner: false, pendingRequestCount: null });
    await svc.rename('o', 'g1', 'New name');
    expect(repo.updateGroup).toHaveBeenCalledWith('g1', { name: 'New name' });
    await expect(svc.rename('k', 'g1', 'Mine')).rejects.toMatchObject({ code: 'FORBIDDEN' });
    await svc.newCode('o', 'g1');
    expect(repo.updateGroup).toHaveBeenLastCalledWith(
      'g1',
      { code: expect.stringMatching(GROUP_CODE_PATTERN), codeCreatedAt: NOW },
      {},
    );
    repo.updateGroup.mockRejectedValueOnce({ code: '23505' });
    await svc.newCode('o', 'g1');
    await expect(svc.newCode('k', 'g1')).rejects.toMatchObject({ code: 'FORBIDDEN' });
  });

  it('exports isMember, memberGroupIds, memberIds', async () => {
    await expect(svc.isMember('g1', 'o')).resolves.toBe(true);
    await expect(svc.memberGroupIds('o')).resolves.toEqual(['g1']);
    await expect(svc.memberIds(['g1'])).resolves.toEqual(['o', 'k']);
  });

  it('BR-GRP-04/05: leave hands over, removal leaves a notice, empty groups are deleted', async () => {
    await svc.removeMember('o', 'g1', 'o');
    expect(repo.deleteMember).toHaveBeenCalledWith('g1', 'o', {});
    expect(repo.setOwner).toHaveBeenCalledWith('g1', 'k', {});
    expect(repo.insertRemovedNotice).not.toHaveBeenCalled();

    await svc.removeMember('o', 'g1', 'k');
    expect(repo.insertRemovedNotice).toHaveBeenCalledWith('k', 'Housemates', {});

    repo.listMembers.mockResolvedValueOnce([{ userId: 'o', joinedAt: NOW }] as never);
    await svc.removeMember('o', 'g1', 'o');
    expect(repo.deleteGroup).toHaveBeenCalledWith('g1', {});

    await expect(svc.removeMember('k', 'g1', 'z')).rejects.toMatchObject({ code: 'FORBIDDEN' });
    await expect(svc.removeMember('o', 'g1', 'z')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.isMember.mockResolvedValueOnce(false);
    await expect(svc.removeMember('x', 'g1', 'x')).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });

  it('notices are returned once with their text', async () => {
    repo.takeRemovedNotices.mockResolvedValueOnce([
      Object.assign(new (class {})(), {
        id: 'n1',
        userId: 'k',
        groupName: 'Kopi',
        createdAt: NOW,
      }) as never,
    ]);
    expect((await svc.takeNotices('k')).items).toEqual([
      {
        id: 'n1',
        kind: 'removed_from_group',
        groupName: 'Kopi',
        message: 'You were removed from Kopi',
        createdAt: NOW.toISOString(),
      },
    ]);
  });

  it('join request by code pushes the owner; refusals', async () => {
    repo.isMember.mockResolvedValueOnce(false);
    const dto = await svc.requestToJoin(kev, 'grp-7kq2');
    expect(dto).toMatchObject({ groupId: 'g1', status: 'pending', user: { id: 'k' } });
    expect(notifications.notify).toHaveBeenCalledWith('join_request', ['o'], {
      requesterName: 'Kev',
      groupName: 'Housemates',
      groupId: 'g1',
      requestId: dto.id,
    });
    await expect(svc.requestToJoin(kev, 'bad')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    await expect(svc.requestToJoin(kev, 'GRP-7KQ2')).rejects.toMatchObject({
      code: 'ALREADY_MEMBER',
    });
    repo.isMember.mockResolvedValueOnce(false);
    repo.findPendingJoin.mockResolvedValueOnce(jr());
    await expect(svc.requestToJoin(kev, 'GRP-7KQ2')).rejects.toMatchObject({
      code: 'REQUEST_EXISTS',
    });
    repo.isMember.mockResolvedValueOnce(false);
    repo.findPendingJoin.mockResolvedValueOnce(jr({ expiresAt: new Date(NOW.getTime() - 1) }));
    await svc.requestToJoin(kev, 'GRP-7KQ2');
    expect(repo.setJoinStatus).toHaveBeenCalledWith('j1', 'expired', NOW, {});
  });

  it('approve: adds the member and pushes; limits and expiry refuse', async () => {
    repo.isMember.mockImplementation((_g: string, u: string) => Promise.resolve(u === 'o'));
    const ok = await svc.approve(owner, 'j1');
    expect(ok).toMatchObject({ status: 'approved', user: { id: 'k', displayName: 'Kev' } });
    expect(repo.insertMember).toHaveBeenCalledWith('g1', 'k', NOW, {});
    expect(notifications.notify).toHaveBeenCalledWith('join_approved', ['k'], {
      groupName: 'Housemates',
      groupId: 'g1',
    });
    repo.countMembers.mockResolvedValueOnce(10);
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'GROUP_FULL' });
    repo.countMemberships.mockResolvedValueOnce(5);
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'GROUP_LIMIT_REACHED' });
    repo.findJoinRequestForUpdate.mockResolvedValueOnce(
      jr({ expiresAt: new Date(NOW.getTime() - 1) }),
    );
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'REQUEST_EXPIRED' });
    expect(repo.setJoinStatus).toHaveBeenCalledWith('j1', 'expired', NOW, {});
    repo.findJoinRequestForUpdate.mockResolvedValueOnce(jr({ status: 'expired' }));
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'REQUEST_EXPIRED' });
    repo.findJoinRequestForUpdate.mockResolvedValueOnce(jr({ status: 'approved' }));
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    repo.findJoinRequestForUpdate.mockResolvedValueOnce(null);
    await expect(svc.approve(owner, 'j1')).rejects.toMatchObject({ code: 'NOT_FOUND' });
    // A member who is not the owner: 403; an outsider: 404.
    await expect(svc.approve(Object.assign(new User(), { id: 'o2' }), 'j1')).rejects.toMatchObject({
      code: 'NOT_FOUND',
    });
    repo.isMember.mockResolvedValue(true);
    await expect(svc.approve(kev, 'j1')).rejects.toMatchObject({ code: 'FORBIDDEN' });
  });

  it('decline and list join requests (owner only)', async () => {
    expect((await svc.decline(owner, 'j1')).status).toBe('declined');
    expect(repo.setJoinStatus).toHaveBeenCalledWith('j1', 'declined', NOW, {});
    repo.listPendingJoinRequests.mockResolvedValueOnce([
      {
        id: 'j1',
        group_id: 'g1',
        status: 'pending',
        created_at: NOW,
        expires_at: NOW,
        cursor_ts: 'x',
        user_id: 'k',
        username: null,
        display_name: 'Kev',
        avatar_key: null,
      },
    ]);
    const page = await svc.listJoinRequests('o', 'g1', undefined);
    expect(page.items[0]).toMatchObject({ groupName: 'Housemates', user: { username: '' } });
    await expect(svc.listJoinRequests('k', 'g1', undefined)).rejects.toMatchObject({
      code: 'FORBIDDEN',
    });
  });

  it('handOverOwnedGroups transfers or deletes each owned group (BR-ACC-08)', async () => {
    repo.listOwnedForUpdate.mockResolvedValue([{ id: 'g1' }, { id: 'g2' }] as never);
    repo.listMembers
      .mockResolvedValueOnce([
        { userId: 'u', joinedAt: new Date('2026-01-01') },
        { userId: 'v', joinedAt: new Date('2026-02-01') },
      ] as never)
      .mockResolvedValueOnce([{ userId: 'u', joinedAt: new Date('2026-01-01') }] as never);
    const result = await svc.handOverOwnedGroups('u', {} as never);
    expect(result).toEqual({ transferred: [{ groupId: 'g1', newOwnerId: 'v' }], deleted: ['g2'] });
    expect(repo.setOwner).toHaveBeenCalledWith('g1', 'v', {});
    expect(repo.deleteGroup).toHaveBeenCalledWith('g2', {});
  });
});
