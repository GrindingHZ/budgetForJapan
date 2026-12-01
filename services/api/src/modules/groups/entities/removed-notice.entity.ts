import { Column, Entity, Index } from 'typeorm';
import { BaseEntity } from '../../../database/base.entity';

/** "You were removed from <group>", shown once (BR-GRP-05); delete the row once shown. */
@Entity('removed_notices')
@Index('ix_removed_notices_user', ['userId'])
export class RemovedNotice extends BaseEntity {
  @Column('uuid')
  userId!: string;

  @Column({ type: 'text' })
  groupName!: string;
}
