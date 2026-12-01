import { Column, Entity, PrimaryColumn } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';

export const OVERRIDE_CLASSES = ['business', 'person'] as const;
export type OverrideClass = (typeof OVERRIDE_CLASSES)[number];

/** The user's "This is a shop / person" setting (BR-KEY-02). Sync id = counterpartyKey. */
@Entity('counterparty_overrides')
export class CounterpartyOverride extends SyncedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @PrimaryColumn({ type: 'text' })
  counterpartyKey!: string;

  @Column({ type: 'text' })
  class!: OverrideClass;
}
