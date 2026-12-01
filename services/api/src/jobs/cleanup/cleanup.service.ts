import { Injectable } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { addDays } from '../../common/time/time.rules';
import { SyncService } from '../../modules/sync/sync.service';
import { CleanupRepository } from './cleanup.repository';

export const FRIEND_REQUEST_EXPIRY_DAYS = 30;
export const AI_CACHE_DAYS = 30;

export interface CleanupReport {
  joinRequestsExpired: number;
  friendRequestsExpired: number;
  tombstonesPurged: Record<string, number>;
  aiCachePurged: number;
  pushThrottlesPurged: number;
}

/** cleanup-daily, 03:00 MYT (spec 13.10). */
@Injectable()
export class CleanupService {
  constructor(
    private readonly repo: CleanupRepository,
    private readonly sync: SyncService,
    private readonly clock: Clock,
  ) {}

  async run(): Promise<CleanupReport> {
    const now = this.clock.now();
    return {
      joinRequestsExpired: await this.repo.expireJoinRequests(now),
      friendRequestsExpired: await this.repo.expireFriendRequests(
        addDays(now, -FRIEND_REQUEST_EXPIRY_DAYS),
        now,
      ),
      tombstonesPurged: await this.sync.purgeTombstones(now),
      aiCachePurged: await this.repo.purgeAiCache(addDays(now, -AI_CACHE_DAYS)),
      // Reaction throttle rows older than a day carry no information (spec 7.5).
      pushThrottlesPurged: await this.repo.purgePushThrottles(addDays(now, -1)),
    };
  }
}
