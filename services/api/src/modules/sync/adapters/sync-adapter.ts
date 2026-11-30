import { ClassConstructor } from 'class-transformer';
import { EntityManager } from 'typeorm';
import { SyncedEntity } from '../../../database/base.entity';
import { SyncEntityName } from '../sync.rules';

export interface LoadedRow<R> {
  row: R;
  ownerId: string;
}

/**
 * How one synced entity is read and written by SyncService. Adapters call the owning module's
 * service (TR-BE-01); SyncService holds the LWW flow.
 */
export interface SyncAdapter<R extends SyncedEntity = SyncedEntity> {
  readonly entity: SyncEntityName;
  readonly dataClass: ClassConstructor<object>;
  /** Problem with the record id itself, or null. */
  idProblem(id: string): string | null;
  loadForUpdate(userId: string, id: string, m: EntityManager): Promise<LoadedRow<R> | null>;
  /** Pure checks on upsert data (after class-validator). */
  dataProblems(id: string, data: Record<string, unknown>): string[];
  /** Checks that need the database (e.g. TR-SYN-12 known category). */
  dbProblems(
    userId: string,
    id: string,
    data: Record<string, unknown>,
    existing: R | null,
    m: EntityManager,
  ): Promise<string[]>;
  /** Problems with deleting this record (e.g. default categories, BR-CAT-05). */
  deleteProblems(id: string): string[];
  /** A new row object with the upsert data applied (never mutates `existing`). */
  build(userId: string, id: string, data: Record<string, unknown>, existing: R | null): R;
  /** A copy of `existing` for a tombstone. */
  copy(existing: R): R;
  save(row: R, m: EntityManager): Promise<R>;
  recordId(row: R): string;
  toData(row: R): Record<string, unknown>;
  listChangedSince(userId: string, since: string, limit: number, m: EntityManager): Promise<R[]>;
  /** Side effects in the same transaction (crowd votes, TR-SYN-14). */
  afterWrite?(userId: string, before: R | null, after: R, m: EntityManager): Promise<void>;
}

export const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function str(data: Record<string, unknown>, key: string): string {
  const v = data[key];
  return typeof v === 'string' ? v : '';
}

export function strOrNull(data: Record<string, unknown>, key: string): string | null {
  const v = data[key];
  return typeof v === 'string' ? v : null;
}

export function bool(data: Record<string, unknown>, key: string): boolean {
  return data[key] === true;
}

export function int(data: Record<string, unknown>, key: string): number {
  const v = data[key];
  return typeof v === 'number' ? v : NaN;
}
