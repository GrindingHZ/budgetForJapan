import { Column, Entity, PrimaryColumn } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';
import type {
  CaptureFormat,
  CounterpartyClass,
  PaymentSource,
  PaymentType,
} from '../payments.rules';

/** A saved payment (spec 13.5). Waiting payments never reach the server (BR-PRV-02). */
@Entity('payments')
export class Payment extends SyncedEntity {
  /** UUID v7 chosen by the client (TR-API-02). */
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  userId!: string;

  /** numeric(14,2) as an exact decimal string, never a float. */
  @Column({ type: 'numeric', precision: 14, scale: 2 })
  amount!: string;

  @Column({ type: 'text', default: 'MYR' })
  currency!: string;

  @Column({ type: 'text' })
  type!: PaymentType;

  @Column({ type: 'boolean', default: false })
  ownTransfer!: boolean;

  @Column({ type: 'text' })
  counterpartyName!: string;

  @Column({ type: 'text' })
  counterpartyKey!: string;

  @Column({ type: 'text' })
  counterpartyClass!: CounterpartyClass;

  @Column({ type: 'text', nullable: true })
  categoryId!: string | null;

  @Column({ type: 'text', nullable: true })
  note!: string | null;

  @Column({ type: 'timestamptz' })
  paidAt!: Date;

  @Column({ type: 'text' })
  source!: PaymentSource;

  @Column({ type: 'text', nullable: true })
  sourcePackage!: string | null;

  /** Owner-only (BR-PRV-03). Redacted from logs. */
  @Column({ type: 'text', nullable: true })
  rawNotificationText!: string | null;

  @Column({ type: 'text', nullable: true })
  notificationKey!: string | null;

  @Column({ type: 'text' })
  dedupKey!: string;

  @Column({ type: 'text' })
  captureFormat!: CaptureFormat;

  @Column({ type: 'boolean', default: false })
  edited!: boolean;

  @Column({ type: 'boolean', default: false })
  hiddenFromLeaderboards!: boolean;
}
