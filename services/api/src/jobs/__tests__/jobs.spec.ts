import { SyncService } from '../../modules/sync/sync.service';
import { CleanupRepository } from '../cleanup/cleanup.repository';
import { CleanupService } from '../cleanup/cleanup.service';
import { advisoryLockKey } from '../job-lock.rules';

describe('job-lock.rules (TR-JOB-01)', () => {
  it('stable, distinct, positive 63-bit keys', () => {
    const a = advisoryLockKey('cleanup-daily');
    expect(a).toBe(advisoryLockKey('cleanup-daily'));
    expect(a).not.toBe(advisoryLockKey('account-deletion'));
    expect(BigInt(a)).toBeGreaterThanOrEqual(0n);
    expect(BigInt(a)).toBeLessThan(2n ** 63n);
  });
});

describe('CleanupService (spec 13.10)', () => {
  it('expires requests, purges tombstones and the AI cache with the right cutoffs', async () => {
    const now = new Date('2026-11-30T19:00:00.000Z');
    const repo = {
      expireJoinRequests: jest.fn().mockResolvedValue(1),
      expireFriendRequests: jest.fn().mockResolvedValue(2),
      purgeAiCache: jest.fn().mockResolvedValue(3),
      purgePushThrottles: jest.fn().mockResolvedValue(5),
    } as unknown as jest.Mocked<CleanupRepository>;
    const sync = {
      purgeTombstones: jest.fn().mockResolvedValue({ payments: 4 }),
    } as unknown as jest.Mocked<SyncService>;
    const report = await new CleanupService(repo, sync, { now: () => now }).run();
    expect(report).toEqual({
      joinRequestsExpired: 1,
      friendRequestsExpired: 2,
      tombstonesPurged: { payments: 4 },
      aiCachePurged: 3,
      pushThrottlesPurged: 5,
    });
    expect(repo.purgePushThrottles).toHaveBeenCalledWith(new Date('2026-11-29T19:00:00.000Z'));
    expect(repo.expireFriendRequests).toHaveBeenCalledWith(
      new Date('2026-10-31T19:00:00.000Z'),
      now,
    );
    expect(repo.purgeAiCache).toHaveBeenCalledWith(new Date('2026-10-31T19:00:00.000Z'));
    expect(sync.purgeTombstones).toHaveBeenCalledWith(now);
  });
});
