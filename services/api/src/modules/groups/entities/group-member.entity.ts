import { Column, Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

@Entity('group_members')
@Index('ix_group_members_user', ['userId'])
export class GroupMember extends TimestampedEntity {
  @PrimaryColumn('uuid')
  groupId!: string;

  @PrimaryColumn('uuid')
  userId!: string;

  /** Earliest joined member becomes owner when the owner leaves (BR-GRP-04, BR-ACC-08). */
  @Column({ type: 'timestamptz' })
  joinedAt!: Date;
}
