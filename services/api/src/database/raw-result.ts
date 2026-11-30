/**
 * DataSource.query() on Postgres returns `rows` for SELECT/INSERT but `[rows, rowCount]` for
 * UPDATE and DELETE. These helpers read RETURNING rows from either shape.
 */
export function returningRows<T>(raw: unknown): T[] {
  if (
    Array.isArray(raw) &&
    raw.length === 2 &&
    Array.isArray(raw[0]) &&
    typeof raw[1] === 'number'
  ) {
    return raw[0] as T[];
  }
  return Array.isArray(raw) ? (raw as T[]) : [];
}

export function returningCount(raw: unknown): number {
  if (
    Array.isArray(raw) &&
    raw.length === 2 &&
    Array.isArray(raw[0]) &&
    typeof raw[1] === 'number'
  ) {
    return raw[1];
  }
  return Array.isArray(raw) ? raw.length : 0;
}
