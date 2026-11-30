import type { Rng } from './prng.js';

/**
 * UUID version 7 (RFC 9562), the id format of every synced record (spec 12.4). The 48-bit
 * timestamp is the record's own time and the random bits come from the seeded PRNG, so ids
 * are time ordered like the phone's and identical on every run.
 */
export function uuidV7(timeMs: number, rng: Rng): string {
  if (!Number.isSafeInteger(timeMs) || timeMs < 0) throw new Error(`bad uuid time ${timeMs}`);
  const b = rng.bytes(16);
  let t = timeMs;
  for (let i = 5; i >= 0; i--) {
    b[i] = t % 256;
    t = Math.floor(t / 256);
  }
  b[6] = 0x70 | ((b[6] as number) & 0x0f);
  b[8] = 0x80 | ((b[8] as number) & 0x3f);
  const hex = [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

export const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
