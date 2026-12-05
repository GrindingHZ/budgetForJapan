import { CaptureTemplatesService } from '../../capture/capture-templates.service';
import { CategoriesService } from '../../categories/categories.service';
import { Clock } from '../../../common/time/clock';
import { GroupsService } from '../../groups/groups.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { CrowdDirectoryService } from '../../suggestions/crowd-directory.service';
import { AccountResetService } from '../account-reset.service';
import { User } from '../entities/user.entity';
import { UsersRepository } from '../users.repository';
import { UsersService } from '../users.service';

describe('AccountResetService (Developer options: delete all data)', () => {
  const calls: string[] = [];
  const m = {};
  const repo = {
    transaction: jest.fn((fn: (mm: unknown) => unknown) => fn(m)),
    lockUserData: jest.fn(async () => void calls.push('lock')),
    deleteUserData: jest.fn(async () => {
      calls.push('delete');
      return { payments: 3 };
    }),
    raiseSyncWatermark: jest.fn(async () => void calls.push('watermark')),
  } as unknown as jest.Mocked<UsersRepository>;
  const groups = {
    handOverOwnedGroups: jest.fn(async () => {
      calls.push('groups');
      return { transferred: [{ groupId: 'g', newOwnerId: 'v' }], deleted: ['g2'] };
    }),
  } as unknown as GroupsService;
  const crowd = {
    removeAllVotes: jest.fn(async () => {
      calls.push('votes');
      return 2;
    }),
  } as unknown as CrowdDirectoryService;
  const captureTemplates = {
    removeVoter: jest.fn(async () => {
      calls.push('template marks');
      return 1;
    }),
  } as unknown as CaptureTemplatesService;
  const categories = {
    ensureDefaults: jest.fn(async () => void calls.push('defaults')),
  } as unknown as CategoriesService;
  const users = {
    toMe: jest.fn(async (u: User) => ({ id: u.id, avatarUrl: u.avatarKey })),
  } as unknown as UsersService;
  const storage = new InMemoryObjectStorage();
  const clock: Clock = { now: () => new Date('2026-12-04T02:00:00.000Z') };
  const svc = new AccountResetService(
    repo,
    users,
    groups,
    crowd,
    captureTemplates,
    categories,
    storage,
    clock,
  );

  it('deletes the photos, then in one locked transaction everything else, defaults last', async () => {
    storage.objects.add('posts/u1/a.jpg');
    storage.objects.add('avatars/u1/b.jpg');
    storage.objects.add('posts/u2/c.jpg');
    const user = Object.assign(new User(), { id: 'u1', avatarKey: 'avatars/u1/b.jpg' });
    const res = await svc.reset(user);
    expect(res).toEqual({
      me: { id: 'u1', avatarUrl: null },
      objectsDeleted: 2,
      groupsTransferred: 1,
      groupsDeleted: 1,
      resetAt: '2026-12-04T02:00:00.000Z',
    });
    expect(calls).toEqual([
      'lock',
      'groups',
      'votes',
      'template marks',
      'delete',
      'watermark',
      'defaults',
    ]);
    expect(repo.deleteUserData).toHaveBeenCalledWith('u1', m);
    expect([...storage.objects]).toEqual(['posts/u2/c.jpg']);
  });
});
