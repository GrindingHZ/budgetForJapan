import { Injectable, Logger } from '@nestjs/common';
import { decodeTimeIdCursor, encodeCursor, MAX_PAGE_LIMIT } from '../../common/pagination/cursor';
import { Clock } from '../../common/time/clock';
import { NotificationListDto } from './dto/notifications.dto';
import {
  buildMessage,
  INBOX_DEFAULT_WINDOW_HOURS,
  NotificationEvent,
  NotificationPayload,
  REACTION_THROTTLE_MINUTES,
  throttleKey,
  uniqueRecipients,
} from './notifications.rules';
import { InboxRow, NotificationsRepository } from './notifications.repository';

export interface NotifyResult {
  /** Users who passed the settings filter (and the throttle). */
  recipients: string[];
  stored: number;
  throttled: boolean;
}

const EMPTY: NotifyResult = { recipients: [], stored: 0, throttled: false };

/**
 * Event → inbox row per recipient (spec 7.5, ADR 0021). Respects each user's toggles
 * (BR-PSH-01) and throttles reactions (1 per post per 10 min, TC-PSH-02). Texts come from
 * notifications.rules, which never sees raw notification text (BR-PSH-02). A failure is logged
 * and never fails the caller's request.
 */
@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    private readonly repo: NotificationsRepository,
    private readonly clock: Clock,
  ) {}

  async notify<E extends NotificationEvent>(
    event: E,
    recipientUserIds: readonly string[],
    payload: NotificationPayload<E>,
  ): Promise<NotifyResult> {
    try {
      const all = uniqueRecipients(recipientUserIds);
      if (all.length === 0) return EMPTY;
      const off = new Set(await this.repo.usersWithEventOff(event, all));
      const recipients = all.filter((id) => !off.has(id));
      if (recipients.length === 0) return EMPTY;

      const now = this.clock.now();
      const key = throttleKey(event, payload);
      if (key) {
        const ok = await this.repo.tryTakeThrottle(key, now, REACTION_THROTTLE_MINUTES * 60_000);
        if (!ok) return { ...EMPTY, recipients, throttled: true };
      }

      await this.repo.insertForUsers(recipients, event, buildMessage(event, payload), now);
      return { recipients, stored: recipients.length, throttled: false };
    } catch (err) {
      this.logger.warn(
        { event, err: err instanceof Error ? err.message : String(err) },
        'Notification failed; ignored',
      );
      return EMPTY;
    }
  }

  /** GET /v1/me/notifications. */
  async list(
    userId: string,
    after: string | undefined,
    limit = MAX_PAGE_LIMIT,
  ): Promise<NotificationListDto> {
    const since = new Date(this.clock.now().getTime() - INBOX_DEFAULT_WINDOW_HOURS * 3_600_000);
    const rows = await this.repo.page(userId, decodeTimeIdCursor(after), since, limit);
    const last = rows[rows.length - 1];
    return {
      items: rows.map(toDto),
      nextCursor: last ? encodeCursor({ t: last.cursor_ts, i: last.id }) : null,
    };
  }
}

function toDto(r: InboxRow): NotificationListDto['items'][number] {
  return {
    id: r.id,
    type: r.type,
    title: r.title,
    body: r.body,
    target: r.target_type && r.target_id ? { type: r.target_type, id: r.target_id } : null,
    createdAt: r.created_at.toISOString(),
  };
}
