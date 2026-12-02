import { Column, Entity, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/** Notification event types users can switch off (BR-PSH-01, spec 7.5). */
export const NOTIFICATION_EVENTS = [
  'friend_request_received',
  'friend_request_accepted',
  'join_request',
  'join_approved',
  'new_post',
  'reaction',
  'insight_ready',
] as const;
export type NotificationEvent = (typeof NOTIFICATION_EVENTS)[number];

@Entity('notification_settings')
export class NotificationSetting extends TimestampedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @PrimaryColumn({ type: 'text' })
  event!: NotificationEvent;

  @Column({ type: 'boolean' })
  enabled!: boolean;
}
