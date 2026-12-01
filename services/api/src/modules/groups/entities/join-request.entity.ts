import { Column, Entity, Index } from 'typeorm';
import { BaseEntity } from '../../../database/base.entity';

export const JOIN_REQUEST_STATUSES = [
  'pending',
  'approved',
  'declined',
  'cancelled',
  'expired',
] as const;
export type JoinRequestStatus = (typeof JOIN_REQUEST_STATUSES)[number];

/** BR-GRP-03. Partial unique index on pending (group, user) in the migration; 7-day expiry. */
@Entity('join_requests')
@Index('ix_join_requests_group', ['groupId', 'status'])
@Index('ix_join_requests_user', ['userId', 'status'])
export class JoinRequest extends BaseEntity {
  @Column('uuid')
  groupId!: string;

  @Column('uuid')
  userId!: string;

  @Column({ type: 'text', default: 'pending' })
  status!: JoinRequestStatus;

  @Column({ type: 'timestamptz' })
  expiresAt!: Date;

  @Column({ type: 'timestamptz', nullable: true })
  decidedAt!: Date | null;
}
