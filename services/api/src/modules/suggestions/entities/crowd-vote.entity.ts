import { Column, Entity, PrimaryColumn, UpdateDateColumn, CreateDateColumn } from 'typeorm';

/**
 * One user's vote for a business key + type (BR-CRD-01). The voter is stored only as an
 * HMAC-SHA256 of the user id (BR-CRD-03), never the id itself.
 */
@Entity('crowd_votes')
export class CrowdVote {
  @PrimaryColumn({ type: 'text' })
  voterHash!: string;

  @PrimaryColumn({ type: 'text' })
  counterpartyKey!: string;

  @PrimaryColumn({ type: 'text' })
  type!: 'spent' | 'received';

  @Column({ type: 'text' })
  canonicalId!: string;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;
}
