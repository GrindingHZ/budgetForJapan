import { Column, Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

@Entity('devices')
export class Device extends TimestampedEntity {
  /** Client device id (sync_state.deviceId on the phone). */
  @PrimaryColumn({ type: 'text' })
  id!: string;

  @Index('ix_devices_user_id')
  @Column('uuid')
  userId!: string;

  /** Null when the build has no Firebase project (push disabled). */
  @Column({ type: 'text', nullable: true, unique: true })
  fcmToken!: string | null;

  @Column({ type: 'text', nullable: true })
  appVersion!: string | null;

  @Column({ type: 'timestamptz' })
  lastSeenAt!: Date;
}
