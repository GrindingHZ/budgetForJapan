/**
 * Malaysia time (MYT = Asia/Kuala_Lumpur, UTC+8, no DST). Every day and month boundary is in
 * MYT (BR-BUD-01); instants are stored and sent in UTC.
 */

export const MYT_OFFSET_MS = 8 * 60 * 60 * 1000;
export const DAY_MS = 24 * 60 * 60 * 1000;

const MONTH_PATTERN = /^(\d{4})-(0[1-9]|1[0-2])$/;

export interface MonthRange {
  /** Inclusive UTC instant of 00:00 MYT on the 1st. */
  start: Date;
  /** Exclusive UTC instant of 00:00 MYT on the 1st of the next month. */
  end: Date;
}

function pad2(n: number): string {
  return n.toString().padStart(2, '0');
}

/** Wall-clock fields of an instant in MYT. */
function mytParts(instant: Date): { year: number; month: number; day: number; weekday: number } {
  const shifted = new Date(instant.getTime() + MYT_OFFSET_MS);
  return {
    year: shifted.getUTCFullYear(),
    month: shifted.getUTCMonth() + 1,
    day: shifted.getUTCDate(),
    weekday: shifted.getUTCDay(),
  };
}

export function isValidMonth(month: string): boolean {
  return MONTH_PATTERN.test(month);
}

function parseMonth(month: string): { year: number; month: number } {
  const m = MONTH_PATTERN.exec(month);
  if (!m) throw new Error(`Invalid month: ${month}`);
  return { year: Number(m[1]), month: Number(m[2]) };
}

/** YYYY-MM of an instant in MYT. */
export function mytMonthOf(instant: Date): string {
  const p = mytParts(instant);
  return `${p.year}-${pad2(p.month)}`;
}

/** YYYY-MM-DD of an instant in MYT (post paid_on, BR-PST-02). */
export function mytDateOf(instant: Date): string {
  const p = mytParts(instant);
  return `${p.year}-${pad2(p.month)}-${pad2(p.day)}`;
}

/** 0 = Sunday … 6 = Saturday, in MYT. */
export function mytWeekday(instant: Date): number {
  return mytParts(instant).weekday;
}

export function mytMonthRange(month: string): MonthRange {
  const { year, month: m } = parseMonth(month);
  const start = Date.UTC(year, m - 1, 1) - MYT_OFFSET_MS;
  const end = Date.UTC(year, m, 1) - MYT_OFFSET_MS;
  return { start: new Date(start), end: new Date(end) };
}

export function addMonths(month: string, delta: number): string {
  const { year, month: m } = parseMonth(month);
  const index = year * 12 + (m - 1) + delta;
  return `${Math.floor(index / 12)}-${pad2((index % 12) + 1)}`;
}

export function previousMonth(month: string): string {
  return addMonths(month, -1);
}

export function daysInMonth(month: string): number {
  const { year, month: m } = parseMonth(month);
  return new Date(Date.UTC(year, m, 0)).getUTCDate();
}

/** Day of the month (1-based) of an instant in MYT. */
export function mytDayOfMonth(instant: Date): number {
  return mytParts(instant).day;
}

export function addDays(instant: Date, days: number): Date {
  return new Date(instant.getTime() + days * DAY_MS);
}

export function addMinutes(instant: Date, minutes: number): Date {
  return new Date(instant.getTime() + minutes * 60 * 1000);
}
