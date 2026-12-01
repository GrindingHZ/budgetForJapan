import { decodeCursor, encodeCursor, toPage } from '../pagination/cursor';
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
});
