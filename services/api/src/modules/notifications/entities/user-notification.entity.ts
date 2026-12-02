import { Column, CreateDateColumn, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';
import type { NotificationEvent } from '../../users/entities/notification-setting.entity';
import type { NotificationTargetType } from '../notifications.rules';

/** One alert in a user's inbox; the app shows new ones as local notifications after a sync. */
@Entity('user_notifications')
@Index('ix_user_notifications_user_created', ['userId', 'createdAt', 'id'])
export class UserNotification {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column('uuid')
  userId!: string;

  @Column({ type: 'text' })
  type!: NotificationEvent;

  @Column({ type: 'text' })
  title!: string;

  @Column({ type: 'text' })
  body!: string;

  @Column({ type: 'text', nullable: true })
  targetType!: NotificationTargetType | null;

  @Column({ type: 'text', nullable: true })
  targetId!: string | null;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;
}
