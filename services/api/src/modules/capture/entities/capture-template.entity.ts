import { Column, CreateDateColumn, Entity, Index, PrimaryColumn, UpdateDateColumn } from 'typeorm';
import type { CounterpartyKind } from '../../ai/ai.types';
import type { CategoryType } from '../../categories/categories.rules';

export type TemplateStatus = 'candidate' | 'trusted' | 'rejected';

/** A learned notification template (ADR 0025): masked skeletons plus the AI's verdict. */
@Entity('capture_templates')
@Index('ix_capture_templates_app_status', ['app', 'status'])
@Index('ix_capture_templates_status_updated', ['status', 'updatedAt'])
export class CaptureTemplate {
  /** sha256 of version, app and both skeletons (skeleton.ts templateId). */
  @PrimaryColumn({ type: 'text' })
  id!: string;

  @Column({ type: 'text' })
  app!: string;

  @Column({ type: 'text' })
  title!: string;

  @Column({ type: 'text' })
  body!: string;

  @Column({ type: 'boolean' })
  isPayment!: boolean;

  @Column({ type: 'text', nullable: true })
  type!: CategoryType | null;

  @Column({ type: 'text' })
  counterpartyKind!: CounterpartyKind;

  @Column({ type: 'text', nullable: true })
  categoryId!: string | null;

  @Column({ type: 'integer', nullable: true })
  amountIndex!: number | null;

  @Column({ type: 'real' })
  confidence!: number;

  @Column({ type: 'text', default: 'candidate' })
  status!: TemplateStatus;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;

  @Column({ type: 'timestamptz', default: () => 'now()' })
  lastSeenAt!: Date;
}
