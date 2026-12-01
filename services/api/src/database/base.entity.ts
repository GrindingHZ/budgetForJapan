import { Column, CreateDateColumn, PrimaryGeneratedColumn, UpdateDateColumn } from 'typeorm';

/** created_at / updated_at on every table (spec 13.5). */
export abstract class TimestampedEntity {
  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;
}

/** Base entity with a server-generated uuid id (spec 13.2 database/base entity). */
export abstract class BaseEntity extends TimestampedEntity {
  @PrimaryGeneratedColumn('uuid')
  id!: string;
}

/**
 * Columns shared by every synced, user-owned table (TR-SYN-10..13): the client's updatedAt,
 * the device that wrote it (LWW tiebreak), a version counter, the global change sequence and a
 * soft-delete tombstone. deleted_at is a plain column so TypeORM never hides tombstones.
 * Each entity declares its own user_id column (part of the PK for most synced tables).
 */
export abstract class SyncedEntity extends TimestampedEntity {
  @Column({ type: 'timestamptz' })
  clientUpdatedAt!: Date;

  @Column({ type: 'text' })
  deviceId!: string;

  @Column({ type: 'integer', default: 1 })
  version!: number;

  /** bigint from sync_change_seq; pg returns it as a string. */
  @Column({ type: 'bigint' })
  changeSeq!: string;

  @Column({ type: 'timestamptz', nullable: true })
  deletedAt!: Date | null;
}
