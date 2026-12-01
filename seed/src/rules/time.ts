/**
 * MYT helpers (BRIEF: Asia/Kuala_Lumpur, UTC+8, no DST). All month and day boundaries are MYT.
 * Dates are handled as epoch milliseconds; a "day" is a calendar date in MYT.
 */

export const MYT_OFFSET_MS = 8 * 60 * 60 * 1000;
export const MINUTE_MS = 60 * 1000;
export const HOUR_MS = 60 * MINUTE_MS;
export const DAY_MS = 24 * HOUR_MS;

export interface MonthRef {
  year: number;
  /** 1–12 */
  month: number;
}

export function monthKey(m: MonthRef): string {
  return `${m.year}-${m.month.toString().padStart(2, '0')}`;
}

export function addMonths(m: MonthRef, n: number): MonthRef {
  const idx = m.year * 12 + (m.month - 1) + n;
  return { year: Math.floor(idx / 12), month: (idx % 12) + 1 };
}

export function daysInMonth(m: MonthRef): number {
  return new Date(Date.UTC(m.year, m.month, 0)).getUTCDate();
}

/** Epoch ms of a MYT wall-clock time. */
export function mytTime(m: MonthRef, day: number, hour = 0, minute = 0, second = 0): number {
  return Date.UTC(m.year, m.month - 1, day, hour, minute, second) - MYT_OFFSET_MS;
}

/** The MYT calendar parts of an instant. */
export function mytParts(ms: number): {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
  weekday: number;
} {
  const d = new Date(ms + MYT_OFFSET_MS);
  return {
    year: d.getUTCFullYear(),
    month: d.getUTCMonth() + 1,
    day: d.getUTCDate(),
    hour: d.getUTCHours(),
    minute: d.getUTCMinutes(),
    weekday: d.getUTCDay(),
  };
}

export function monthOf(ms: number): MonthRef {
  const p = mytParts(ms);
  return { year: p.year, month: p.month };
}

/** "2026-11-30": the MYT date of an instant (posts.paid_on, BR-PST-02). */
export function mytDate(ms: number): string {
  const p = mytParts(ms);
  return `${p.year}-${p.month.toString().padStart(2, '0')}-${p.day.toString().padStart(2, '0')}`;
}

/** ISO string with the MYT offset, for readable snapshots. */
export function isoMyt(ms: number): string {
  const d = new Date(ms + MYT_OFFSET_MS).toISOString();
  return `${d.slice(0, 19)}+08:00`;
}

/** Parses an ISO date-time; a bare date means 00:00 MYT. */
export function parseInstant(text: string): number {
  const iso = /^\d{4}-\d{2}-\d{2}$/.test(text) ? `${text}T00:00:00+08:00` : text;
  const ms = Date.parse(iso);
  if (Number.isNaN(ms)) throw new Error(`bad date-time "${text}"`);
  return ms;
}
