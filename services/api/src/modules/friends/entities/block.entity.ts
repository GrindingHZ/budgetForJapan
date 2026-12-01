import { Entity, Index, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/** BR-FRD-04. */
@Entity('blocks')
@Index('ix_blocks_blocked', ['blockedId'])
export class Block extends TimestampedEntity {
  @PrimaryColumn('uuid')
  blockerId!: string;

  @PrimaryColumn('uuid')
  blockedId!: string;
}
