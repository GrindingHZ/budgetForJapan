import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';
import { AppError } from '../errors/app-error';

/** Opaque cursor pagination (TR-API-03): ?cursor=<opaque>&limit=1..50 (default 20). */
export const DEFAULT_PAGE_LIMIT = 20;
export const MAX_PAGE_LIMIT = 50;

export class PageQueryDto {
  @ApiPropertyOptional({ description: 'Opaque cursor from a previous nextCursor.' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  cursor?: string;

  @ApiPropertyOptional({ minimum: 1, maximum: MAX_PAGE_LIMIT, default: DEFAULT_PAGE_LIMIT })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(MAX_PAGE_LIMIT)
  limit?: number;
}

export interface Page<T> {
  items: T[];
  nextCursor: string | null;
}

export function encodeCursor(value: Record<string, unknown>): string {
  return Buffer.from(JSON.stringify(value), 'utf8').toString('base64url');
}

/** Decodes a cursor made by encodeCursor; a tampered cursor is a VALIDATION_FAILED error. */
export function decodeCursor<T extends Record<string, unknown>>(cursor: string): T {
  try {
    const parsed: unknown = JSON.parse(Buffer.from(cursor, 'base64url').toString('utf8'));
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) return parsed as T;
  } catch {
    // fall through
  }
  throw AppError.validation('The cursor is not valid.', { field: 'cursor' });
}

/**
 * Builds a page from rows fetched with limit + 1: the extra row only tells that more exist.
 */
export function toPage<T>(
  rows: T[],
  limit: number,
  cursorOf: (last: T) => Record<string, unknown>,
): Page<T> {
  const hasMore = rows.length > limit;
  const items = hasMore ? rows.slice(0, limit) : rows;
  const last = items[items.length - 1];
  return { items, nextCursor: hasMore && last !== undefined ? encodeCursor(cursorOf(last)) : null };
}

/**
 * SQL for a timestamptz column as ISO-8601 UTC with microseconds. Keyset cursors use it so
 * rows with the same millisecond are neither skipped nor repeated (JS Dates keep only ms).
 */
export function sqlIsoMicros(column: string): string {
  return `to_char(${column} AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')`;
}

/** A decoded {t, i} keyset cursor (timestamp text + id), validated. */
export function decodeTimeIdCursor(cursor: string | undefined): { t: string; i: string } | null {
  if (cursor === undefined) return null;
  const c = decodeCursor<{ t?: unknown; i?: unknown }>(cursor);
  if (
    typeof c.t !== 'string' ||
    typeof c.i !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,6})?Z$/.test(c.t) ||
    !/^[0-9a-f-]{36}$/i.test(c.i)
  ) {
    throw AppError.validation('The cursor is not valid.', { field: 'cursor' });
  }
  return { t: c.t, i: c.i };
}
