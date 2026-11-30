import { Column, Entity, PrimaryColumn } from 'typeorm';
import { TimestampedEntity } from '../../../database/base.entity';

export const SUMMARY_SOURCES = ['ai', 'template'] as const;
export type SummarySource = (typeof SUMMARY_SOURCES)[number];

/** Stored monthly insight (BR-INS-01/06). month is YYYY-MM in MYT. */
@Entity('insights')
export class Insight extends TimestampedEntity {
  @PrimaryColumn('uuid')
  userId!: string;

  @PrimaryColumn({ type: 'text' })
  month!: string;

  @Column({ type: 'jsonb' })
  facts!: unknown;

  @Column({ type: 'text' })
  summary!: string;

  @Column({ type: 'text' })
  summarySource!: SummarySource;

  @Column({ type: 'text', nullable: true })
  model!: string | null;
}
