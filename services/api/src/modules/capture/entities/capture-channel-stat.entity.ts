import { Column, Entity, PrimaryColumn } from 'typeorm';

/** Templates learned per notification channel, for promotion channels (ADR 0025). */
@Entity('capture_channel_stats')
export class CaptureChannelStat {
  @PrimaryColumn({ type: 'text' })
  app!: string;

  @PrimaryColumn({ type: 'text' })
  channel!: string;

  @Column({ type: 'integer', default: 0 })
  payments!: number;

  @Column({ type: 'integer', default: 0 })
  nonPayments!: number;
}
