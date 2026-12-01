import { Column, CreateDateColumn, Entity, PrimaryColumn, UpdateDateColumn } from 'typeorm';

/** Vote counts per key, type and canonical category (BR-CRD-02). No user identities. */
@Entity('crowd_directory')
export class CrowdDirectoryEntry {
  @PrimaryColumn({ type: 'text' })
  counterpartyKey!: string;

  @PrimaryColumn({ type: 'text' })
  type!: 'spent' | 'received';

  @PrimaryColumn({ type: 'text' })
  canonicalId!: string;

  @Column({ type: 'integer' })
  votes!: number;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;
}
