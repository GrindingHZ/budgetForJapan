import { Logger } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { ScheduleModule, SchedulerRegistry } from '@nestjs/schedule';
import { DataSource } from 'typeorm';
import { AppModule } from '../../app.module';
import { AppConfig } from '../../config/app-config';
import { MediaService } from '../../modules/media/media.service';
import { InsightsService } from '../../modules/insights/insights.service';
import { SyncService } from '../../modules/sync/sync.service';
import { AccountDeletionService } from '../../modules/users/account-deletion.service';
import { CleanupRepository } from '../cleanup/cleanup.repository';
import { CleanupService } from '../cleanup/cleanup.service';
import { advisoryLockKey } from '../job-lock.rules';
import { JOB_TIME_ZONE, JobScheduler, JobSchedulerModule } from '../job-scheduler';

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
  it('expires requests, purges tombstones, old throttles, notifications, orphan photos, stale templates and AI usage with the right cutoffs', async () => {
    const now = new Date('2026-11-30T19:00:00.000Z');
    const repo = {
      expireJoinRequests: jest.fn().mockResolvedValue(1),
      expireFriendRequests: jest.fn().mockResolvedValue(2),
      purgePushThrottles: jest.fn().mockResolvedValue(5),
      purgeNotifications: jest.fn().mockResolvedValue(7),
      referencedPhotoKeys: jest.fn().mockResolvedValue(new Set(['k'])),
      referencedAvatarKeys: jest.fn().mockResolvedValue(new Set(['a'])),
      purgeStaleCandidates: jest.fn().mockResolvedValue(8),
      purgeAiUsage: jest.fn().mockResolvedValue(9),
    } as unknown as jest.Mocked<CleanupRepository>;
    const sync = {
      purgeTombstones: jest.fn().mockResolvedValue({ payments: 4 }),
    } as unknown as jest.Mocked<SyncService>;
    const media = {
      deleteOrphanPhotos: jest.fn(async (_cutoff: Date, referenced: (k: string[]) => unknown) => {
        await referenced(['k']);
        return 6;
      }),
      deleteOrphanAvatars: jest.fn(async (_cutoff: Date, referenced: (k: string[]) => unknown) => {
        await referenced(['a']);
        return 3;
      }),
    } as unknown as jest.Mocked<MediaService>;
    const report = await new CleanupService(repo, sync, media, { now: () => now }).run();
    expect(report).toEqual({
      joinRequestsExpired: 1,
      friendRequestsExpired: 2,
      tombstonesPurged: { payments: 4 },
      pushThrottlesPurged: 5,
      notificationsPurged: 7,
      orphanPhotosDeleted: 6,
      orphanAvatarsDeleted: 3,
      templateCandidatesPurged: 8,
      aiUsagePurged: 9,
    });
    // ADR 0025: candidates unseen for 30 days; quota rows older than 7 days.
    expect(repo.purgeStaleCandidates).toHaveBeenCalledWith(new Date('2026-10-31T19:00:00.000Z'));
    expect(repo.purgeAiUsage).toHaveBeenCalledWith('2026-11-23');
    expect(repo.purgePushThrottles).toHaveBeenCalledWith(new Date('2026-11-29T19:00:00.000Z'));
    expect(repo.purgeNotifications).toHaveBeenCalledWith(new Date('2026-10-31T19:00:00.000Z'));
    expect(repo.expireFriendRequests).toHaveBeenCalledWith(
      new Date('2026-10-31T19:00:00.000Z'),
      now,
    );
    expect(sync.purgeTombstones).toHaveBeenCalledWith(now);
    expect(media.deleteOrphanPhotos).toHaveBeenCalledWith(
      new Date('2026-11-29T19:00:00.000Z'),
      expect.any(Function),
    );
    expect(repo.referencedPhotoKeys).toHaveBeenCalledWith(['k']);
    expect(media.deleteOrphanAvatars).toHaveBeenCalledWith(
      new Date('2026-11-29T19:00:00.000Z'),
      expect.any(Function),
    );
    expect(repo.referencedAvatarKeys).toHaveBeenCalledWith(['a']);
  });
});

describe('JobScheduler (TR-JOB-01)', () => {
  const locked = { value: true };
  const query = jest.fn(async (sql: string) =>
    sql.includes('pg_try_advisory_lock') ? [{ locked: locked.value }] : [],
  );
  const dataSource = {
    createQueryRunner: () => ({ connect: jest.fn(), release: jest.fn(), query }),
  };
  const cleanup = { run: jest.fn().mockResolvedValue({ ok: 1 }) };
  const insights = { runMonthlyJob: jest.fn().mockResolvedValue({ written: 0 }) };
  const deletion = { processPending: jest.fn().mockResolvedValue([{}, {}]) };

  async function start() {
    const moduleRef = await Test.createTestingModule({
      imports: [ScheduleModule.forRoot()],
      providers: [
        JobScheduler,
        { provide: DataSource, useValue: dataSource },
        { provide: CleanupService, useValue: cleanup },
        { provide: InsightsService, useValue: insights },
        { provide: AccountDeletionService, useValue: deletion },
      ],
    }).compile();
    await moduleRef.init();
    return moduleRef;
  }

  it('schedules the three jobs in MYT', async () => {
    const moduleRef = await start();
    const jobs = moduleRef.get(SchedulerRegistry).getCronJobs();
    const spec = (name: string) => {
      const job = jobs.get(name);
      return { cron: job?.cronTime.source, tz: job?.cronTime.timeZone };
    };
    expect([...jobs.keys()].sort()).toEqual([
      'account-deletion',
      'cleanup-daily',
      'insights-monthly',
    ]);
    expect(spec('insights-monthly')).toEqual({ cron: '30 0 1 * *', tz: JOB_TIME_ZONE });
    expect(spec('cleanup-daily')).toEqual({ cron: '0 3 * * *', tz: JOB_TIME_ZONE });
    expect(spec('account-deletion')).toEqual({ cron: '*/15 * * * *', tz: JOB_TIME_ZONE });
    // 03:00 MYT is 19:00 UTC the day before.
    const next = jobs.get('cleanup-daily')?.nextDate().toUTC();
    expect(next?.hour).toBe(19);
    expect(next?.minute).toBe(0);
    await moduleRef.close();
  });

  it('runs each job under its advisory lock and skips when another instance holds it', async () => {
    const moduleRef = await start();
    const scheduler = moduleRef.get(JobScheduler);
    await scheduler.cleanupDaily();
    await scheduler.insightsMonthly();
    await scheduler.accountDeletion();
    expect(cleanup.run).toHaveBeenCalledTimes(1);
    expect(insights.runMonthlyJob).toHaveBeenCalledTimes(1);
    expect(deletion.processPending).toHaveBeenCalledTimes(1);
    expect(query).toHaveBeenCalledWith(expect.stringContaining('pg_try_advisory_lock'), [
      advisoryLockKey('cleanup-daily'),
    ]);

    locked.value = false;
    await scheduler.cleanupDaily();
    expect(cleanup.run).toHaveBeenCalledTimes(1);

    locked.value = true;
    const logError = jest.spyOn(Logger.prototype, 'error').mockImplementation(() => undefined);
    cleanup.run.mockRejectedValueOnce(new Error('boom'));
    await expect(scheduler.cleanupDaily()).resolves.toBeUndefined();
    expect(logError).toHaveBeenCalledWith(expect.stringContaining('cleanup-daily failed'));
    logError.mockRestore();
    await moduleRef.close();
  });
});

describe('the API process schedules jobs', () => {
  const scheduled = (env: Record<string, string>, connectDatabase?: boolean) =>
    AppModule.register({ config: AppConfig.fromEnv(env), connectDatabase }).imports?.includes(
      JobSchedulerModule,
    );

  it('in development and production, never under test or without a database', () => {
    expect(scheduled({ NODE_ENV: 'development' })).toBe(true);
    expect(
      scheduled({
        NODE_ENV: 'production',
        DATABASE_URL: 'postgres://prod',
        CLERK_SECRET_KEY: 'sk_live_x',
        CROWD_HASH_SECRET: 'h'.repeat(16),
        S3_BUCKET: 'b',
        S3_ENDPOINT: 'https://x.supabase.co/storage/v1/s3',
        AWS_ACCESS_KEY_ID: 'a',
        AWS_SECRET_ACCESS_KEY: 's',
        AWS_REGION: 'ap-southeast-1',
      }),
    ).toBe(true);
    expect(scheduled({ NODE_ENV: 'test' })).toBe(false);
    expect(scheduled({ NODE_ENV: 'development' }, false)).toBe(false);
  });
});
