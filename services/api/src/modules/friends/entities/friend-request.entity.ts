import { Column, Entity, Index } from 'typeorm';
import { BaseEntity } from '../../../database/base.entity';

export const FRIEND_REQUEST_STATUSES = [
  'pending',
  'accepted',
  'declined',
  'cancelled',
  'expired',
] as const;
export type FriendRequestStatus = (typeof FRIEND_REQUEST_STATUSES)[number];

/**
 * BR-FRD-02. A partial unique index (migration) allows one pending request per unordered pair.
 * Expiry (30 days after created_at) is applied by cleanup-daily.
 */
@Entity('friend_requests')
@Index('ix_friend_requests_to', ['toUserId', 'status'])
@Index('ix_friend_requests_from', ['fromUserId', 'status'])
export class FriendRequest extends BaseEntity {
  @Column('uuid')
  fromUserId!: string;

  @Column('uuid')
  toUserId!: string;

  @Column({ type: 'text', default: 'pending' })
  status!: FriendRequestStatus;

  @Column({ type: 'timestamptz', nullable: true })
  decidedAt!: Date | null;
}
