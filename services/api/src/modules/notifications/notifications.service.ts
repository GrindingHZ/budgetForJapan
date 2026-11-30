import { Injectable, Logger } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { DevicesService } from '../devices/devices.service';
import {
  buildMessage,
  NotificationEvent,
  NotificationPayload,
  REACTION_THROTTLE_MINUTES,
  throttleKey,
  uniqueRecipients,
} from './notifications.rules';
import { NotificationsRepository } from './notifications.repository';
import { PushMessage, PushSender } from './push-sender';

export interface NotifyResult {
  /** Users who passed the settings filter (and the throttle). */
  recipients: string[];
  /** Messages handed to the sender. */
  sent: number;
  throttled: boolean;
  invalidTokensRemoved: number;
}

const EMPTY: NotifyResult = { recipients: [], sent: 0, throttled: false, invalidTokensRemoved: 0 };

/**
 * Event → push (spec 7.5). Respects each user's toggles (BR-PSH-01), throttles reaction pushes
 * (1 per post per 10 min, TC-PSH-02), removes tokens FCM rejects (TC-PSH-03). Texts come from
 * notifications.rules, which never sees raw notification text (BR-PSH-02). A push failure is
 * logged and never fails the caller's request.
 */
@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    private readonly repo: NotificationsRepository,
    private readonly devices: DevicesService,
    private readonly sender: PushSender,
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

      const key = throttleKey(event, payload);
      if (key) {
        const ok = await this.repo.tryTakeThrottle(
          key,
          this.clock.now(),
          REACTION_THROTTLE_MINUTES * 60_000,
        );
        if (!ok) return { ...EMPTY, recipients, throttled: true };
      }

      const message = buildMessage(event, payload);
      const tokens = await this.devices.tokensForUsers(recipients);
      const messages: PushMessage[] = tokens.map((t) => ({
        token: t.token,
        title: message.title,
        body: message.body,
        data: message.data,
      }));
      const removed = await this.deliver(messages);
      return { recipients, sent: messages.length, throttled: false, invalidTokensRemoved: removed };
    } catch (err) {
      this.logger.warn(
        { event, err: err instanceof Error ? err.message : String(err) },
        'Push failed; ignored',
      );
      return EMPTY;
    }
  }

  /** Data-only message {type: "sync"}: tells the users' phones to pull (spec 12.6). */
  async sendSync(userIds: readonly string[]): Promise<number> {
    try {
      const tokens = await this.devices.tokensForUsers(uniqueRecipients(userIds));
      await this.deliver(tokens.map((t) => ({ token: t.token, data: { type: 'sync' } })));
      return tokens.length;
    } catch (err) {
      this.logger.warn(
        { err: err instanceof Error ? err.message : String(err) },
        'Sync push failed',
      );
      return 0;
    }
  }

  /** POST /v1/dev/push-test: a visible test push to the caller's devices (dev only). */
  async sendTest(userId: string): Promise<{ devices: number; pushEnabled: boolean }> {
    const tokens = await this.devices.tokensForUsers([userId]);
    await this.deliver(
      tokens.map((t) => ({
        token: t.token,
        title: 'BoLui',
        body: 'Test notification from the dev server',
        data: { type: 'test', id: userId },
      })),
    );
    return { devices: tokens.length, pushEnabled: this.sender.enabled };
  }

  /** Sends and removes the tokens FCM reports as invalid. Returns how many were removed. */
  private async deliver(messages: PushMessage[]): Promise<number> {
    if (messages.length === 0) return 0;
    const results = await this.sender.send(messages);
    let removed = 0;
    for (const r of results) {
      if (r.invalidToken) removed += await this.devices.removeToken(r.token);
    }
    return removed;
  }
}
