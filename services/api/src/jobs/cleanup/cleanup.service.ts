import { Injectable } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { addDays } from '../../common/time/time.rules';
import {
  AI_USAGE_RETENTION_DAYS,
  CANDIDATE_EXPIRY_DAYS,
  utcDay,
} from '../../modules/capture/capture.rules';
import { ORPHAN_PHOTO_HOURS } from '../../modules/media/media.rules';
import { MediaService } from '../../modules/media/media.service';
import { INBOX_RETENTION_DAYS } from '../../modules/notifications/notifications.rules';
import { SyncService } from '../../modules/sync/sync.service';
import { CleanupRepository } from './cleanup.repository';

export const FRIEND_REQUEST_EXPIRY_DAYS = 30;

export interface CleanupReport {
  joinRequestsExpired: number;
  friendRequestsExpired: number;
  tombstonesPurged: Record<string, number>;
  pushThrottlesPurged: number;
  notificationsPurged: number;
  orphanPhotosDeleted: number;
  orphanAvatarsDeleted: number;
  templateCandidatesPurged: number;
  aiUsagePurged: number;
}

/** cleanup-daily, 03:00 MYT (spec 13.10). */
@Injectable()
export class CleanupService {
  constructor(
    private readonly repo: CleanupRepository,
    private readonly sync: SyncService,
    private readonly media: MediaService,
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
      // Reaction throttle rows older than a day carry no information (spec 7.5).
      pushThrottlesPurged: await this.repo.purgePushThrottles(addDays(now, -1)),
      notificationsPurged: await this.repo.purgeNotifications(addDays(now, -INBOX_RETENTION_DAYS)),
      orphanPhotosDeleted: await this.media.deleteOrphanPhotos(
        new Date(now.getTime() - ORPHAN_PHOTO_HOURS * 3_600_000),
        (keys) => this.repo.referencedPhotoKeys(keys),
      ),
      // An avatar upload never saved with PUT /v1/me/avatar, or one whose delete failed.
      orphanAvatarsDeleted: await this.media.deleteOrphanAvatars(
        new Date(now.getTime() - ORPHAN_PHOTO_HOURS * 3_600_000),
        (keys) => this.repo.referencedAvatarKeys(keys),
      ),
      templateCandidatesPurged: await this.repo.purgeStaleCandidates(
        addDays(now, -CANDIDATE_EXPIRY_DAYS),
      ),
      aiUsagePurged: await this.repo.purgeAiUsage(utcDay(addDays(now, -AI_USAGE_RETENTION_DAYS))),
    };
  }
}
