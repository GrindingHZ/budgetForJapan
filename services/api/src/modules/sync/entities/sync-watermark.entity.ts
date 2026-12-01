import { Column, Entity, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

/**
 * Highest change_seq of the user's tombstones purged after 90 days (TR-SYN-06). A pull cursor
 * below it may have missed a delete, so the server tells that phone to do a full re-pull.
 */
@Entity('sync_watermarks')
export class SyncWatermark extends TimestampedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @Column({ type: 'bigint' })
  purgedThroughSeq!: string;
}
