import { MediaService } from '../../media/media.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { AppError } from '../../../common/errors/app-error';
import { ClerkGateway } from '../../auth/clerk/clerk.gateway';
import { CategoriesService } from '../../categories/categories.service';
import { User } from '../entities/user.entity';
import { UsersRepository } from '../users.repository';
import { isUniqueViolation, UsersService } from '../users.service';

const NOW = new Date('2026-11-30T00:00:00Z');

function makeUser(over: Partial<User> = {}): User {
  return Object.assign(new User(), {
    id: 'u1',
    clerkUserId: 'dev_meiling',
    email: null,
    username: 'meiling',
    displayName: 'meiling',
    usernameChangedAt: null,
    previousUsername: null,
    consentVersion: null,
    consentAt: null,
    friendCode: 'ABCD2345',
    avatarKey: null,
    deletionRequestedAt: null,
    status: 'active',
    createdAt: NOW,
    updatedAt: NOW,
    ...over,
  });
}

describe('UsersService', () => {
  const repo = {
    transaction: jest.fn((fn: (m: unknown) => unknown) => fn({})),
    findById: jest.fn(),
    findByClerkId: jest.fn(),
    findByUsername: jest.fn(),
    isUsernameTaken: jest.fn(),
    insertIfMissing: jest.fn(),
    update: jest.fn(),
    searchByUsername: jest.fn(),
    findActiveBy: jest.fn(),
  } as unknown as jest.Mocked<UsersRepository>;
  const categories = { ensureDefaults: jest.fn() } as unknown as jest.Mocked<CategoriesService>;
  const clerk = {
    getUser: jest.fn(),
    deleteUser: jest.fn(),
  } as unknown as jest.Mocked<ClerkGateway>;
  const clock = { now: () => new Date(NOW) };
  const svc = new UsersService(
    repo,
    categories,
    clerk,
    clock,
    new MediaService(new InMemoryObjectStorage()),
  );

  beforeEach(() => {
    jest.clearAllMocks();
    repo.transaction.mockImplementation(((fn: (m: unknown) => unknown) => fn({})) as never);
  });

  it('resolveDevUser returns an existing user or creates one with default categories', async () => {
    const existing = makeUser();
    repo.findByUsername.mockResolvedValueOnce(existing);
    await expect(svc.resolveDevUser('MeiLing')).resolves.toBe(existing);
    repo.findByUsername.mockResolvedValueOnce(null);
    repo.insertIfMissing.mockResolvedValueOnce(makeUser({ id: 'u2' }));
    await expect(svc.resolveDevUser('kev.new')).resolves.toMatchObject({ id: 'u2' });
    expect(repo.insertIfMissing.mock.calls[0][0]).toMatchObject({
      clerkUserId: 'dev_kev.new',
      username: 'kev.new',
    });
    expect(categories.ensureDefaults).toHaveBeenCalledWith('u2', {});
    await expect(svc.resolveDevUser('9bad')).rejects.toMatchObject({ code: 'UNAUTHENTICATED' });
  });

  it('createUser retries on a unique violation and reports a taken username', async () => {
    repo.findByUsername.mockResolvedValueOnce(null);
    repo.insertIfMissing
      .mockRejectedValueOnce({ code: '23505' })
      .mockResolvedValueOnce(makeUser({ id: 'u3' }));
    repo.findByClerkId.mockResolvedValueOnce(null);
    repo.findByUsername.mockResolvedValueOnce(null);
    await expect(svc.resolveDevUser('aiman.k')).resolves.toMatchObject({ id: 'u3' });

    repo.findByUsername.mockResolvedValueOnce(null);
    repo.insertIfMissing.mockRejectedValueOnce({ driverError: { code: '23505' } });
    repo.findByClerkId.mockResolvedValueOnce(makeUser({ id: 'raced' }));
    await expect(svc.resolveDevUser('raced')).resolves.toMatchObject({ id: 'raced' });

    repo.findByUsername.mockResolvedValueOnce(null);
    repo.insertIfMissing.mockRejectedValueOnce({ code: '23505' });
    repo.findByClerkId.mockResolvedValueOnce(null);
    repo.findByUsername.mockResolvedValueOnce(makeUser());
    await expect(svc.resolveDevUser('taken')).rejects.toMatchObject({ code: 'USERNAME_TAKEN' });

    repo.findByUsername.mockResolvedValueOnce(null);
    repo.insertIfMissing.mockRejectedValueOnce(new Error('boom'));
    await expect(svc.resolveDevUser('boom')).rejects.toThrow('boom');
    expect(isUniqueViolation(null)).toBe(false);
  });

  it('resolveClerkUser creates a user from the Clerk profile (BR-ACC-04 default name)', async () => {
    repo.findByClerkId.mockResolvedValueOnce(null);
    clerk.getUser.mockResolvedValueOnce({
      id: 'user_1',
      email: 'siti@example.com',
      firstName: null,
    });
    repo.insertIfMissing.mockResolvedValueOnce(makeUser({ clerkUserId: 'user_1' }));
    await svc.resolveClerkUser('user_1');
    expect(repo.insertIfMissing.mock.calls[0][0]).toMatchObject({
      displayName: 'siti',
      email: 'siti@example.com',
      username: null,
    });
    const existing = makeUser();
    repo.findByClerkId.mockResolvedValueOnce(existing);
    await expect(svc.resolveClerkUser('user_1')).resolves.toBe(existing);
  });

  it('upsertFromClerk and markDeletingByClerkId', async () => {
    repo.findByClerkId.mockResolvedValueOnce(null);
    repo.insertIfMissing.mockResolvedValueOnce(makeUser());
    await svc.upsertFromClerk({ clerkUserId: 'c1', email: 'a@b.c', firstName: 'Ann' });
    expect(repo.insertIfMissing.mock.calls[0][0]).toMatchObject({ displayName: 'Ann' });
    repo.findByClerkId.mockResolvedValueOnce(makeUser({ email: 'old@b.c' }));
    await svc.upsertFromClerk({ clerkUserId: 'c1', email: 'new@b.c', firstName: 'Ann' });
    expect(repo.update).toHaveBeenCalledWith('u1', { email: 'new@b.c' });
    repo.findByClerkId.mockResolvedValueOnce(makeUser({ email: 'same@b.c' }));
    await svc.upsertFromClerk({ clerkUserId: 'c1', email: 'same@b.c', firstName: null });
    expect(repo.update).toHaveBeenCalledTimes(1);

    repo.findByClerkId.mockResolvedValueOnce(null);
    await expect(svc.markDeletingByClerkId('c9')).resolves.toBe(false);
    repo.findByClerkId.mockResolvedValueOnce(makeUser());
    await expect(svc.markDeletingByClerkId('c1')).resolves.toBe(true);
    expect(repo.update).toHaveBeenLastCalledWith('u1', {
      status: 'deleting',
      deletionRequestedAt: NOW,
    });
  });

  it('updateMe: TC-AUTH-04 rules and consent', async () => {
    await expect(svc.updateMe(makeUser(), { username: 'ab' })).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    await expect(svc.updateMe(makeUser(), { displayName: ' ' })).rejects.toMatchObject({
      code: 'VALIDATION_FAILED',
    });
    repo.isUsernameTaken.mockResolvedValueOnce(true);
    await expect(
      svc.updateMe(makeUser({ username: null }), { username: 'ABC' }),
    ).rejects.toMatchObject({ code: 'USERNAME_TAKEN' });

    repo.isUsernameTaken.mockResolvedValueOnce(false);
    const first = await svc.updateMe(makeUser({ username: null }), { username: 'a_b.c' });
    expect(first).toMatchObject({
      username: 'a_b.c',
      usernameChangedAt: null,
      needsUsername: false,
    });

    repo.isUsernameTaken.mockResolvedValueOnce(false);
    const changed = makeUser();
    const res = await svc.updateMe(changed, { username: 'meiling2' });
    expect(repo.update).toHaveBeenLastCalledWith('u1', {
      username: 'meiling2',
      previousUsername: 'meiling',
      usernameChangedAt: NOW,
    });
    expect(res.usernameChangeAllowedAt).toBe('2026-12-30T00:00:00.000Z');

    await expect(
      svc.updateMe(makeUser({ usernameChangedAt: new Date('2026-11-20T00:00:00Z') }), {
        username: 'other',
      }),
    ).rejects.toMatchObject({ code: 'USERNAME_CHANGE_TOO_SOON' });
    // Same username again is a no-op.
    repo.update.mockClear();
    await svc.updateMe(makeUser({ usernameChangedAt: new Date('2026-11-20T00:00:00Z') }), {
      username: 'MEILING',
    });
    expect(repo.update).not.toHaveBeenCalled();

    const consented = await svc.updateMe(makeUser(), { consentVersion: '1', displayName: 'Mei' });
    expect(consented).toMatchObject({
      consentVersion: '1',
      consentAt: NOW.toISOString(),
      needsConsent: false,
      displayName: 'Mei',
    });

    repo.isUsernameTaken.mockResolvedValueOnce(false);
    repo.update.mockRejectedValueOnce({ code: '23505' });
    await expect(
      svc.updateMe(makeUser({ username: null }), { username: 'race' }),
    ).rejects.toMatchObject({ code: 'USERNAME_TAKEN' });
    repo.update.mockRejectedValueOnce(new Error('db'));
    await expect(svc.updateMe(makeUser(), { displayName: 'X' })).rejects.toThrow('db');
  });

  it('usernameAvailable', async () => {
    await expect(svc.usernameAvailable(makeUser(), '1x')).resolves.toEqual({
      username: '1x',
      available: false,
      reason: 'invalid',
    });
    await expect(svc.usernameAvailable(makeUser(), 'MeiLing')).resolves.toEqual({
      username: 'meiling',
      available: true,
      reason: null,
    });
    repo.isUsernameTaken.mockResolvedValueOnce(true);
    await expect(svc.usernameAvailable(makeUser(), 'abc')).resolves.toMatchObject({
      available: false,
      reason: 'taken',
    });
    repo.isUsernameTaken.mockResolvedValueOnce(false);
    await expect(svc.usernameAvailable(makeUser(), 'abcd')).resolves.toMatchObject({
      available: true,
    });
  });

  it('requestDeletion is idempotent', async () => {
    const u = makeUser();
    await expect(svc.requestDeletion(u)).resolves.toEqual({
      status: 'deleting',
      deletionRequestedAt: NOW.toISOString(),
    });
    await svc.requestDeletion(u);
    expect(repo.update).toHaveBeenCalledTimes(1);
  });

  it('search, friend code, dev users, toMe', async () => {
    await expect(svc.search(makeUser(), '1x')).resolves.toEqual({ items: [], nextCursor: null });
    repo.searchByUsername.mockResolvedValueOnce(
      makeUser({ id: 'u9', username: 'raj.k', displayName: 'Raj' }),
    );
    await expect(svc.search(makeUser(), 'RAJ.K')).resolves.toEqual({
      items: [{ id: 'u9', username: 'raj.k', displayName: 'Raj', avatarUrl: null }],
      nextCursor: null,
    });
    repo.searchByUsername.mockResolvedValueOnce(null);
    await expect(svc.search(makeUser(), 'nobody')).resolves.toEqual({
      items: [],
      nextCursor: null,
    });
    expect(svc.friendCode(makeUser())).toEqual({
      friendCode: 'ABCD2345',
      link: 'bolui://friend/ABCD2345',
    });
    expect(
      (await svc.toMe(makeUser({ usernameChangedAt: new Date('2026-01-01') })))
        .usernameChangeAllowedAt,
    ).toBeNull();
    repo.findById.mockResolvedValueOnce(null);
    await expect(svc.findById('x')).resolves.toBeNull();
    expect(new AppError('NOT_FOUND', 'x').getStatus()).toBe(404);
  });

  it('finds friend request targets by username or friend code / QR link (BR-FRD-01)', async () => {
    const u = makeUser();
    repo.findActiveBy.mockResolvedValue(u);
    await expect(svc.findActiveForFriendRequest({ username: ' MeiLing ' })).resolves.toBe(u);
    expect(repo.findActiveBy).toHaveBeenLastCalledWith({ username: 'meiling' });
    await svc.findActiveForFriendRequest({ friendCode: 'bolui://friend/abcd2345' });
    expect(repo.findActiveBy).toHaveBeenLastCalledWith({ friendCode: 'ABCD2345' });
    repo.findActiveBy.mockClear();
    await expect(svc.findActiveForFriendRequest({ username: '1bad' })).resolves.toBeNull();
    await expect(svc.findActiveForFriendRequest({ friendCode: 'no way!' })).resolves.toBeNull();
    await expect(svc.findActiveForFriendRequest({})).resolves.toBeNull();
    expect(repo.findActiveBy).not.toHaveBeenCalled();
  });
});
