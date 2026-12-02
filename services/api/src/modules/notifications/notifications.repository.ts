import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { sqlIsoMicros } from '../../common/pagination/cursor';
import type {
  BuiltMessage,
  NotificationEvent,
  NotificationTargetType,
} from './notifications.rules';

export interface InboxRow {
  id: string;
  type: NotificationEvent;
  title: string;
  body: string;
  target_type: NotificationTargetType | null;
  target_id: string | null;
  created_at: Date;
  cursor_ts: string;
}

/**
 * Queries of the notifications module. The settings read is one batched query over
 * notification_settings (rows exist only for toggles the user changed; no row = on, BR-PSH-01).
 */
@Injectable()
export class NotificationsRepository {
  constructor(private readonly dataSource: DataSource) {}

  /** Of the given users, those who turned this event off. */
  async usersWithEventOff(event: NotificationEvent, userIds: string[]): Promise<string[]> {
    if (userIds.length === 0) return [];
    const rows: { user_id: string }[] = await this.dataSource.query(
      `SELECT user_id FROM notification_settings
        WHERE event = $1 AND enabled = false AND user_id = ANY($2::uuid[])`,
      [event, userIds],
    );
    return rows.map((r) => r.user_id);
  }

  /**
   * Atomically takes a throttle slot: true when nothing was sent for the key since
   * `now - windowMs` (and records `now`), false otherwise. Safe across API instances.
   */
  async tryTakeThrottle(key: string, now: Date, windowMs: number): Promise<boolean> {
    const rows: unknown[] = await this.dataSource.query(
      `INSERT INTO push_throttles (key, sent_at) VALUES ($1, $2)
       ON CONFLICT (key) DO UPDATE SET sent_at = EXCLUDED.sent_at, updated_at = now()
         WHERE push_throttles.sent_at <= $3
       RETURNING key`,
      [key, now, new Date(now.getTime() - windowMs)],
    );
    return rows.length > 0;
  }

  async insertForUsers(
    userIds: string[],
    event: NotificationEvent,
    message: BuiltMessage,
    now: Date,
  ): Promise<void> {
    await this.dataSource.query(
      `INSERT INTO user_notifications (user_id, type, title, body, target_type, target_id, created_at)
       SELECT u, $2, $3, $4, $5, $6, $7 FROM unnest($1::uuid[]) AS u`,
      [userIds, event, message.title, message.body, message.target.type, message.target.id, now],
    );
  }

  /** The user's items after the keyset position (or created after `since`), oldest first. */
  page(
    userId: string,
    after: { t: string; i: string } | null,
    since: Date,
    limit: number,
  ): Promise<InboxRow[]> {
    const where = after
      ? `(created_at, id) > ($2::timestamptz, $3::uuid)`
      : `created_at > $2::timestamptz`;
    const args = after ? [userId, after.t, after.i, limit] : [userId, since, limit];
    return this.dataSource.query(
      `SELECT id, type, title, body, target_type, target_id, created_at,
              ${sqlIsoMicros('created_at')} AS cursor_ts
         FROM user_notifications
        WHERE user_id = $1 AND ${where}
        ORDER BY created_at, id
        LIMIT $${args.length}`,
      args,
    );
  }
}
