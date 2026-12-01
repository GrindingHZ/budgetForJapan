import { Column, Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/** Last send time of a throttled push, e.g. `reaction:<postId>` (spec 7.5, TC-PSH-02). */
@Entity('push_throttles')
@Index('ix_push_throttles_sent_at', ['sentAt'])
export class PushThrottle extends TimestampedEntity {
  @PrimaryColumn({ type: 'text' })
  key!: string;

  @Column({ type: 'timestamptz' })
  sentAt!: Date;
}
