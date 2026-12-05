import { FakeClerkGateway } from '../../auth/clerk/clerk.gateway';
import { CaptureTemplatesService } from '../../capture/capture-templates.service';
import { GroupsService } from '../../groups/groups.service';
import { InMemoryObjectStorage } from '../../media/object-storage';
import { CrowdDirectoryService } from '../../suggestions/crowd-directory.service';
import { AccountDeletionService } from '../account-deletion.service';
import { User } from '../entities/user.entity';
import { UsersRepository } from '../users.repository';

describe('AccountDeletionService (BR-ACC-08)', () => {
  const m = {};
  const repo = {
    listDeleting: jest.fn(),
    transaction: jest.fn((fn: (mm: unknown) => unknown) => fn(m)),
    deleteUser: jest.fn(),
  } as unknown as jest.Mocked<UsersRepository>;
  const groups = {
    handOverOwnedGroups: jest
      .fn()
      .mockResolvedValue({ transferred: [{ groupId: 'g', newOwnerId: 'v' }], deleted: ['g2'] }),
  } as unknown as GroupsService;
  const crowd = {
    removeAllVotes: jest.fn().mockResolvedValue(3),
  } as unknown as CrowdDirectoryService;
  const captureTemplates = {
    removeVoter: jest.fn().mockResolvedValue(4),
  } as unknown as CaptureTemplatesService;
  const storage = new InMemoryObjectStorage();
  const clerk = new FakeClerkGateway();
  const svc = new AccountDeletionService(repo, groups, crowd, captureTemplates, storage, clerk);

  it('deletes photos, the Clerk user, hands groups over, removes votes, deletes the row', async () => {
    storage.objects.add('posts/u1/a.jpg');
    storage.objects.add('posts/u2/b.jpg');
    const report = await svc.deleteAccount(
      Object.assign(new User(), { id: 'u1', clerkUserId: 'user_abc' }),
    );
    expect(report).toEqual({
      userId: 'u1',
      objectsDeleted: 1,
      votesRemoved: 3,
      templateMarksRemoved: 4,
      groupsTransferred: 1,
      groupsDeleted: 1,
    });
    expect(clerk.deleted).toEqual(['user_abc']);
    expect(repo.deleteUser).toHaveBeenCalledWith('u1', m);
    expect(captureTemplates.removeVoter).toHaveBeenCalledWith('u1', m);
    expect([...storage.objects]).toEqual(['posts/u2/b.jpg']);
  });

  it('dev users have no Clerk account; one failure does not stop the batch', async () => {
    repo.listDeleting.mockResolvedValueOnce([
      Object.assign(new User(), { id: 'bad', clerkUserId: 'user_bad' }),
      Object.assign(new User(), { id: 'u3', clerkUserId: 'dev_x' }),
    ]);
    jest.spyOn(clerk, 'deleteUser').mockRejectedValueOnce(new Error('clerk down'));
    const reports = await svc.processPending();
    expect(reports.map((r) => r.userId)).toEqual(['u3']);
  });
});
