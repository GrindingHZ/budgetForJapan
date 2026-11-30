import { generateGroupCode, GROUP_CODE_PATTERN, pickNextOwner } from '../groups.rules';
import { GroupsRepository } from '../groups.repository';
import { GroupsService } from '../groups.service';

describe('groups.rules (BR-GRP-02, BR-GRP-04)', () => {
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
});

describe('GroupsService.handOverOwnedGroups (BR-ACC-08)', () => {
  it('transfers or deletes each owned group', async () => {
    const repo = {
      listOwnedForUpdate: jest.fn().mockResolvedValue([{ id: 'g1' }, { id: 'g2' }]),
      listMembers: jest
        .fn()
        .mockResolvedValueOnce([
          { userId: 'u', joinedAt: new Date('2026-01-01') },
          { userId: 'v', joinedAt: new Date('2026-02-01') },
        ])
        .mockResolvedValueOnce([{ userId: 'u', joinedAt: new Date('2026-01-01') }]),
      setOwner: jest.fn(),
      deleteGroup: jest.fn(),
    } as unknown as jest.Mocked<GroupsRepository>;
    const result = await new GroupsService(repo).handOverOwnedGroups('u', {} as never);
    expect(result).toEqual({ transferred: [{ groupId: 'g1', newOwnerId: 'v' }], deleted: ['g2'] });
    expect(repo.setOwner).toHaveBeenCalledWith('g1', 'v', {});
    expect(repo.deleteGroup).toHaveBeenCalledWith('g2', {});
  });
});
