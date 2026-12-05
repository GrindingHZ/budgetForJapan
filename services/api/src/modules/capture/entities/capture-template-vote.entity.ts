import { Column, Entity, Index, PrimaryColumn, UpdateDateColumn } from 'typeorm';

/** A voter's latest feedback on a template: saved the card (true) or "Not a payment" (false). */
@Entity('capture_template_votes')
@Index('ix_capture_template_votes_voter', ['voterHash'])
export class CaptureTemplateVote {
  @PrimaryColumn({ type: 'text' })
  templateId!: string;

  @PrimaryColumn({ type: 'text' })
  voterHash!: string;

  @Column({ type: 'boolean' })
  isPayment!: boolean;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;
}
