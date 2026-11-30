import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import type { NotificationEvent } from './notifications.rules';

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
}
