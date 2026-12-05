import { Entity, Index, PrimaryColumn } from 'typeorm';

/** A distinct voter (crowd HMAC, BR-CRD-03) who was answered by or created a template. */
@Entity('capture_template_seen')
@Index('ix_capture_template_seen_voter', ['voterHash'])
export class CaptureTemplateSeen {
  @PrimaryColumn({ type: 'text' })
  templateId!: string;

  @PrimaryColumn({ type: 'text' })
  voterHash!: string;
}
