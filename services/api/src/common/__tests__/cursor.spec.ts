import { returningCount, returningRows } from '../../database/raw-result';
import {
  decodeCursor,
  decodeTimeIdCursor,
  encodeCursor,
  sqlIsoMicros,
  toPage,
} from '../pagination/cursor';
import { AppError } from '../errors/app-error';

describe('cursor pagination (TR-API-03)', () => {
  it('round-trips an opaque cursor', () => {
    const c = encodeCursor({ createdAt: '2026-11-30T00:00:00.000Z', id: 'x' });
    expect(decodeCursor(c)).toEqual({ createdAt: '2026-11-30T00:00:00.000Z', id: 'x' });
  });

  it('rejects tampered cursors', () => {
    expect(() => decodeCursor('!!!')).toThrow(AppError);
    expect(() => decodeCursor(Buffer.from('[1]').toString('base64url'))).toThrow(AppError);
  });

  it('pages rows fetched with limit + 1', () => {
    const rows = [{ id: 1 }, { id: 2 }, { id: 3 }];
    const page = toPage(rows, 2, (r) => ({ id: r.id }));
    expect(page.items).toEqual([{ id: 1 }, { id: 2 }]);
    expect(decodeCursor(page.nextCursor as string)).toEqual({ id: 2 });
    expect(toPage(rows, 3, (r) => ({ id: r.id })).nextCursor).toBeNull();
  });

  it('time + id keyset cursors keep microseconds and reject tampering', () => {
    expect(decodeTimeIdCursor(undefined)).toBeNull();
    const c = { t: '2026-11-30T04:00:00.123456Z', i: '0193f6b2-aaaa-7000-8000-000000000001' };
    expect(decodeTimeIdCursor(encodeCursor(c))).toEqual(c);
    expect(() => decodeTimeIdCursor(encodeCursor({ t: 'yesterday', i: c.i }))).toThrow(AppError);
    expect(() => decodeTimeIdCursor(encodeCursor({ t: c.t, i: 'x' }))).toThrow(AppError);
    expect(sqlIsoMicros('p.created_at')).toContain('HH24:MI:SS.US');
  });

  it('reads RETURNING rows from SELECT and UPDATE/DELETE result shapes', () => {
    expect(returningRows([{ a: 1 }])).toEqual([{ a: 1 }]);
    expect(returningRows([[{ a: 1 }], 1])).toEqual([{ a: 1 }]);
    expect(returningRows(undefined)).toEqual([]);
    expect(returningCount([[{ a: 1 }, { a: 2 }], 2])).toBe(2);
    expect(returningCount([{ a: 1 }])).toBe(1);
    expect(returningCount(null)).toBe(0);
  });
});
