import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { returningCount } from '../../database/raw-result';

/** Maintenance queries of cleanup-daily. */
@Injectable()
export class CleanupRepository {
  constructor(private readonly dataSource: DataSource) {}

  /** BR-GRP-03: join requests expire after 7 days (expires_at). */
  async expireJoinRequests(now: Date): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `UPDATE join_requests SET status = 'expired', decided_at = $1, updated_at = now()
        WHERE status = 'pending' AND expires_at <= $1 RETURNING id`,
      [now],
    );
    return returningCount(raw);
  }

  /** BR-FRD-02: friend requests expire 30 days after they were sent. */
  async expireFriendRequests(cutoff: Date, now: Date): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `UPDATE friend_requests SET status = 'expired', decided_at = $2, updated_at = now()
        WHERE status = 'pending' AND created_at <= $1 RETURNING id`,
      [cutoff, now],
    );
    return returningCount(raw);
  }

  /** push_throttles rows older than the throttle window are useless (spec 7.5). */
  async purgePushThrottles(before: Date): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `DELETE FROM push_throttles WHERE sent_at < $1 RETURNING key`,
      [before],
    );
    return returningCount(raw);
  }

  async purgeNotifications(before: Date): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `DELETE FROM user_notifications WHERE created_at < $1 RETURNING id`,
      [before],
    );
    return returningCount(raw);
  }

  /** ADR 0025: candidates nobody has seen since `before` (their seen marks and votes cascade). */
  async purgeStaleCandidates(before: Date): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `DELETE FROM capture_templates WHERE status = 'candidate' AND last_seen_at < $1 RETURNING id`,
      [before],
    );
    return returningCount(raw);
  }

  /** AI quota counts of days before `beforeDay` (YYYY-MM-DD). */
  async purgeAiUsage(beforeDay: string): Promise<number> {
    const raw: unknown = await this.dataSource.query(
      `DELETE FROM ai_usage WHERE day < $1::date RETURNING scope`,
      [beforeDay],
    );
    return returningCount(raw);
  }

  /** Which of these photo keys a post (deleted or not) still uses. */
  async referencedPhotoKeys(keys: string[]): Promise<Set<string>> {
    if (keys.length === 0) return new Set();
    const rows = await this.dataSource.query<{ photo_key: string }[]>(
      `SELECT DISTINCT photo_key FROM posts WHERE photo_key = ANY($1::text[])`,
      [keys],
    );
    return new Set(rows.map((r) => r.photo_key));
  }

  /** Which of these avatar keys a user still uses as their profile photo. */
  async referencedAvatarKeys(keys: string[]): Promise<Set<string>> {
    if (keys.length === 0) return new Set();
    const rows = await this.dataSource.query<{ avatar_key: string }[]>(
      `SELECT avatar_key FROM users WHERE avatar_key = ANY($1::text[])`,
      [keys],
    );
    return new Set(rows.map((r) => r.avatar_key));
  }
}
