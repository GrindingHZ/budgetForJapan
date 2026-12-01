import type { Business, Persona, SeedData } from '../data/types.js';
import { getDefaultCategory, type Bucket, type CategoryType } from '../rules/categories.js';
import { addMonths, DAY_MS, monthOf, mytParts, mytTime, type MonthRef } from '../rules/time.js';
import type { CategoryRow, UserRow } from './model.js';

/** Month index 0 = lead-in (Aug), 1 = Sep, 2 = Oct (previous), 3 = current month to date. */
export const MONTHS = 4;
export const CURRENT = 3;
export const PREVIOUS = 2;

export interface UserCtx {
  persona: Persona;
  row: UserRow;
  createdMs: number;
  deviceId: string;
  last4: string;
  /** Category rows by id, plus "@ref" aliases for custom categories. */
  categories: Map<string, CategoryRow>;
  myAccountKeys: Set<string>;
}

export interface Ctx {
  data: SeedData;
  now: number;
  months: MonthRef[];
  crowdSecret: string;
  users: Map<string, UserCtx>;
}

export function monthsFor(now: number): MonthRef[] {
  const current = monthOf(now);
  return [addMonths(current, -3), addMonths(current, -2), addMonths(current, -1), current];
}

export function monthStart(m: MonthRef): number {
  return mytTime(m, 1);
}

export function monthEnd(m: MonthRef): number {
  return mytTime(addMonths(m, 1), 1);
}

export function monthIndexOf(ctx: Ctx, ms: number): number {
  return ctx.months.findIndex((m) => ms >= monthStart(m) && ms < monthEnd(m));
}

/** 00:00 MYT of the day `ms` falls on. */
export function startOfMytDay(ms: number): number {
  const p = mytParts(ms);
  return mytTime({ year: p.year, month: p.month }, p.day);
}

export function daysAgo(ctx: Ctx, days: number): number {
  return ctx.now - days * DAY_MS;
}

export function business(ctx: Ctx, id: string): Business {
  const b = ctx.data.businesses.get(id);
  if (!b) throw new Error(`unknown business ${id}`);
  return b;
}

export function userCtx(ctx: Ctx, username: string): UserCtx {
  const u = ctx.users.get(username);
  if (!u) throw new Error(`unknown persona ${username}`);
  return u;
}

export interface ResolvedCategory {
  id: string;
  type: CategoryType;
  bucket: Bucket | null;
  canonicalId: string | null;
  name: string;
  colorHex: string;
}

/** A category ref ("food", "@client_lunches") of a user, as stored. */
export function resolveCategory(u: UserCtx, ref: string): ResolvedCategory {
  const row = u.categories.get(ref);
  if (!row) throw new Error(`${u.persona.username}: unknown category ${ref}`);
  return {
    id: row.id,
    type: row.type,
    bucket: row.bucket,
    canonicalId: row.is_default ? row.id : row.canonical_id,
    name: row.name,
    colorHex: row.color_hex,
  };
}

export function categoryById(u: UserCtx, id: string | null): ResolvedCategory | null {
  if (id === null) return null;
  return resolveCategory(u, id);
}

export function isDefaultRef(ref: string): boolean {
  return getDefaultCategory(ref) !== undefined;
}
