import { Injectable } from '@nestjs/common';
import {
  EVENT_FIELDS,
  NotificationSettingsDto,
  UpdateNotificationSettingsDto,
} from './dto/notification-settings.dto';
import { NOTIFICATION_EVENTS, NotificationEvent } from './entities/notification-setting.entity';
import { UsersRepository } from './users.repository';

/** BR-PSH-01: each notification event can be turned off; default all on (no row = on). */
@Injectable()
export class NotificationSettingsService {
  constructor(private readonly repo: UsersRepository) {}

  async get(userId: string): Promise<NotificationSettingsDto> {
    const rows = await this.repo.listNotificationSettings(userId);
    const dto = {} as NotificationSettingsDto;
    for (const event of NOTIFICATION_EVENTS) {
      dto[EVENT_FIELDS[event]] = rows.find((r) => r.event === event)?.enabled ?? true;
    }
    return dto;
  }

  async update(
    userId: string,
    patch: UpdateNotificationSettingsDto,
  ): Promise<NotificationSettingsDto> {
    const rows = NOTIFICATION_EVENTS.flatMap((event) => {
      const value = patch[EVENT_FIELDS[event]];
      return typeof value === 'boolean' ? [{ userId, event, enabled: value }] : [];
    });
    await this.repo.upsertNotificationSettings(rows);
    return this.get(userId);
  }

  /** For the notifications module (P5): may this event be sent to the user? */
  async isEnabled(userId: string, event: NotificationEvent): Promise<boolean> {
    const settings = await this.get(userId);
    return settings[EVENT_FIELDS[event]];
  }
}
