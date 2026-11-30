import { Column, Entity, PrimaryColumn } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';

/** Names the user's own transfers show (BR-OWN-02). */
@Entity('my_accounts')
export class MyAccount extends SyncedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @PrimaryColumn({ type: 'text' })
  id!: string;

  @Column({ type: 'text' })
  counterpartyKey!: string;

  @Column({ type: 'text' })
  label!: string;
}
