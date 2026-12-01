import { Column, Entity, PrimaryColumn } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';

/** 50/30/20 targets (BR-BUD-07). One row per user with id = "plan". */
@Entity('plan_targets')
export class PlanTarget extends SyncedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @PrimaryColumn({ type: 'text' })
  id!: string;

  @Column({ type: 'integer' })
  needsPct!: number;

  @Column({ type: 'integer' })
  wantsPct!: number;

  @Column({ type: 'integer' })
  savingsPct!: number;
}
