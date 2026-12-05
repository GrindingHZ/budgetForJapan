import { Column, Entity, PrimaryColumn } from 'typeorm';

/** Notifications sent to the AI per UTC day, per voter hash or 'global' (ADR 0025 quota). */
@Entity('ai_usage')
export class AiUsage {
  @PrimaryColumn({ type: 'text' })
  scope!: string;

  /** YYYY-MM-DD (UTC). */
  @PrimaryColumn({ type: 'date' })
  day!: string;

  @Column({ type: 'integer', default: 0 })
  count!: number;
}
