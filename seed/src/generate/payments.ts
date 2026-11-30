import type { PersonaItem } from '../data/types.js';
import { classify, cleanName, counterpartyKey, isOwnTransfer } from '../rules/counterparty.js';
import { dedupKey, manualDedupKey } from '../rules/dedup.js';
import { toMoney, type Sen } from '../rules/money.js';
import { Rng, SEED } from '../rules/prng.js';
import { APP_PACKAGES, getTemplate, rawCounterparty, render, type PaymentTemplate } from '../rules/templates.js';
import { daysInMonth, DAY_MS, HOUR_MS, MINUTE_MS, mytParts, mytTime } from '../rules/time.js';
import { uuidV7 } from '../rules/uuid.js';
import {
  business, CURRENT, MONTHS, PREVIOUS, resolveCategory, startOfMytDay, userCtx,
  type Ctx, type UserCtx,
} from './context.js';
import type { PaymentRow } from './model.js';

/** Seeded payments end 3 hours before "now", so a live E2E capture never collides with them. */
export const LATEST_PAYMENT_GAP_MS = 3 * HOUR_MS;

/** A payment before ids and dedup keys are fixed. */
export interface Draft {
  username: string;
  label: string;
  businessId: string | null;
  personName: string | null;
  paidAt: number;
  amount: Sen;
  /** null = manual (cash) entry. */
  template: PaymentTemplate | null;
  rawName: string;
  vars: { ref: string; last4: string };
  categoryRef: string | null;
  hidden: boolean;
  forceOwnTransfer: boolean;
  edited: boolean;
}

export interface GeneratedPayment {
  row: PaymentRow;
  meta: {
    username: string;
    label: string;
    businessId: string | null;
    personName: string | null;
    categoryRef: string | null;
    paidAtMs: number;
    amountSen: Sen;
    monthIndex: number;
  };
}

function pickAmount(rng: Rng, min: Sen, max: Sen, step: Sen): Sen {
  const n = Math.floor((max - min) / step);
  return min + step * rng.int(0, n);
}

function amountFor(rng: Rng, ctx: Ctx, item: PersonaItem, monthIndex: number): Sen {
  const biz = item.source.kind === 'business' ? business(ctx, item.source.businessId) : null;
  const step = item.step ?? biz?.step ?? 10;
  const spec = item.amount;
  if (spec?.kind === 'fixed') return spec.sen;
  if (spec?.kind === 'perMonth') return spec.sen[monthIndex] as Sen;
  if (spec?.kind === 'range') return pickAmount(rng, spec.min, spec.max, step);
  if (!biz) throw new Error(`${item.label}: no amount`);
  return pickAmount(rng, biz.amount.min, biz.amount.max, step);
}

/** Days of a month a persona can have payments on (history window, current month to date). */
export function availableDays(ctx: Ctx, u: UserCtx, monthIndex: number): number[] {
  const m = ctx.months[monthIndex];
  if (!m) return [];
  if (monthIndex === CURRENT && u.persona.skipCurrentMonth) return [];
  const today = startOfMytDay(ctx.now);
  const historyStart = u.persona.historyDays === null
    ? -Infinity
    : startOfMytDay(ctx.now - u.persona.historyDays * DAY_MS) + DAY_MS;
  const out: number[] = [];
  for (let d = 1; d <= daysInMonth(m); d++) {
    const start = mytTime(m, d);
    if (start >= today) continue;
    if (start < historyStart) continue;
    out.push(d);
  }
  return out;
}

function chooseDays(rng: Rng, ctx: Ctx, u: UserCtx, item: PersonaItem, monthIndex: number): number[] {
  const m = ctx.months[monthIndex];
  if (!m) return [];
  const days = availableDays(ctx, u, monthIndex);
  const s = item.schedule;
  if (s.kind === 'day') return days.includes(s.day) ? [s.day] : [];
  const base = rng.int(s.min, s.max);
  const count = Math.round((base * days.length) / daysInMonth(m));
  let candidates = days;
  if (s.weekday !== null) candidates = days.filter((d) => mytParts(mytTime(m, d, 12)).weekday === s.weekday);
  if (s.weekdays) candidates = days.filter((d) => { const w = mytParts(mytTime(m, d, 12)).weekday; return w >= 1 && w <= 5; });
  if (candidates.length === 0 || count <= 0) return [];
  if (s.weekday !== null || count <= candidates.length) {
    return rng.shuffle(candidates).slice(0, Math.min(count, candidates.length)).sort((a, b) => a - b);
  }
  const out = [...candidates];
  while (out.length < count) out.push(rng.pick(candidates));
  return out.sort((a, b) => a - b);
}

function templateFor(rng: Rng, ctx: Ctx, item: PersonaItem): PaymentTemplate | null {
  const src = item.source;
  switch (src.kind) {
    case 'business':
      return getTemplate(rng.weighted(item.templates ?? business(ctx, src.businessId).pay));
    case 'person':
      return getTemplate(src.template);
    case 'reload':
      return getTemplate('tng_reload');
    case 'atm':
      return getTemplate('maybank_atm');
    case 'cash':
      return null;
  }
}

function rawNameFor(rng: Rng, ctx: Ctx, item: PersonaItem): string {
  const src = item.source;
  switch (src.kind) {
    case 'business':
      return rng.pick(business(ctx, src.businessId).prints);
    case 'person':
    case 'cash':
      return src.name;
    case 'reload':
    case 'atm':
      return '';
  }
}

function randomRef(rng: Rng): string {
  return rng.int(100000, 999999).toString();
}

/** Payments of one persona item over all months. */
function draftsForItem(ctx: Ctx, u: UserCtx, item: PersonaItem): Draft[] {
  const rng = Rng.derive(SEED, `${u.persona.username}|${item.label}`);
  const biz = item.source.kind === 'business' ? business(ctx, item.source.businessId) : null;
  const hours = item.hours ?? biz?.hours ?? [9, 21];
  const out: Draft[] = [];
  let occurrence = 0;
  for (let mi = 0; mi < MONTHS; mi++) {
    const m = ctx.months[mi];
    if (!m) continue;
    for (const day of chooseDays(rng, ctx, u, item, mi)) {
      const paidAt = mytTime(m, day, rng.int(hours[0], hours[1]), rng.int(0, 59), rng.int(0, 59));
      let categoryRef = item.categories[occurrence % item.categories.length] ?? null;
      occurrence++;
      for (const n of item.noise) if (rng.chance(n.weight)) categoryRef = n.value;
      const template = templateFor(rng, ctx, item);
      out.push({
        username: u.persona.username,
        label: item.label,
        businessId: biz?.id ?? null,
        personName: item.source.kind === 'person' ? item.source.name : null,
        paidAt,
        amount: amountFor(rng, ctx, item, mi),
        template,
        rawName: rawNameFor(rng, ctx, item),
        vars: { ref: randomRef(rng), last4: u.last4 },
        categoryRef,
        hidden: item.hidden > 0 && rng.chance(item.hidden),
        forceOwnTransfer: item.source.kind === 'atm',
        edited: item.source.kind === 'atm' || item.source.kind === 'cash',
      });
      if (item.mirror) {
        const mirrorRng = Rng.derive(SEED, `${item.mirror.user}|mirror|${u.persona.username}|${out.length}|${paidAt}`);
        const last = out[out.length - 1] as Draft;
        const target = userCtx(ctx, item.mirror.user);
        out.push({
          username: item.mirror.user,
          label: `mirror:${u.persona.username}:${item.label}`,
          businessId: null,
          personName: item.mirror.name,
          paidAt: paidAt + mirrorRng.int(5, 90) * 1000,
          amount: last.amount,
          template: getTemplate(item.mirror.template),
          rawName: item.mirror.name,
          vars: { ref: randomRef(mirrorRng), last4: target.last4 },
          categoryRef: item.mirror.category,
          hidden: false,
          forceOwnTransfer: false,
          edited: false,
        });
      }
    }
  }
  return out;
}

export function draftAllPayments(ctx: Ctx): Map<string, Draft[]> {
  const byUser = new Map<string, Draft[]>();
  for (const u of ctx.users.values()) byUser.set(u.persona.username, []);
  for (const u of ctx.users.values()) {
    for (const item of u.persona.items) {
      for (const d of draftsForItem(ctx, u, item)) (byUser.get(d.username) as Draft[]).push(d);
    }
  }
  return byUser;
}

/** BR-LB-02 total of one user's drafts in a month (for the tie balancer). */
export function draftLeaderboardTotal(ctx: Ctx, drafts: readonly Draft[], monthIndex: number): Sen {
  const m = ctx.months[monthIndex];
  if (!m) return 0;
  const start = mytTime(m, 1);
  const end = mytTime({ year: m.month === 12 ? m.year + 1 : m.year, month: m.month === 12 ? 1 : m.month + 1 }, 1);
  let total = 0;
  for (const d of drafts) {
    if (d.paidAt < start || d.paidAt >= end || d.hidden) continue;
    const t = d.template;
    if (t !== null && t.type !== 'spent') continue;
    if (draftIsOwnTransfer(ctx, d)) continue;
    if (d.categoryRef !== null) {
      const c = resolveCategory(userCtx(ctx, d.username), d.categoryRef);
      if (c.type !== 'spent') continue;
      if (c.bucket === 'savings') continue;
    }
    total += d.amount;
  }
  return total;
}

function draftText(d: Draft): string | null {
  if (d.template === null) return null;
  const vars = { amount: toMoney(d.amount), merchant: d.rawName, name: d.rawName, ref: d.vars.ref, last4: d.vars.last4 };
  return render(d.template, vars).text;
}

function draftName(d: Draft): string {
  if (d.template === null) return d.rawName;
  return rawCounterparty(d.template, { amount: toMoney(d.amount), merchant: d.rawName, name: d.rawName });
}

export function draftIsOwnTransfer(ctx: Ctx, d: Draft): boolean {
  const name = cleanName(draftName(d));
  const key = counterpartyKey(name);
  return d.forceOwnTransfer || isOwnTransfer(draftText(d), key, userCtx(ctx, d.username).myAccountKeys);
}

/**
 * TC-LB-01: makes two users' previous-month totals equal by adding IKEA purchases to the lower
 * one (and, for a gap under RM 20, one MR DIY purchase to the higher one first).
 */
export function balanceTie(ctx: Ctx, byUser: Map<string, Draft[]>, a: string, b: string): void {
  const rng = Rng.derive(SEED, `tie|${a}|${b}`);
  const da = byUser.get(a) as Draft[];
  const db = byUser.get(b) as Draft[];
  const ta = draftLeaderboardTotal(ctx, da, PREVIOUS);
  const tb = draftLeaderboardTotal(ctx, db, PREVIOUS);
  if (ta === tb) return;
  const [low, high] = ta < tb ? [a, b] : [b, a];
  let gap = Math.abs(ta - tb);
  const m = ctx.months[PREVIOUS];
  if (!m) return;
  const lowUser = userCtx(ctx, low);
  const highUser = userCtx(ctx, high);
  const add = (u: UserCtx, businessId: string, amount: Sen, day: number) => {
    const biz = business(ctx, businessId);
    (byUser.get(u.persona.username) as Draft[]).push({
      username: u.persona.username,
      label: `tie:${businessId}`,
      businessId,
      personName: null,
      paidAt: mytTime(m, day, rng.int(biz.hours[0], biz.hours[1]), rng.int(0, 59), rng.int(0, 59)),
      amount,
      template: getTemplate('maybank_spent_at'),
      rawName: rng.pick(biz.prints),
      vars: { ref: randomRef(rng), last4: u.last4 },
      categoryRef: biz.category,
      hidden: false,
      forceOwnTransfer: false,
      edited: false,
    });
  };
  const days = rng.shuffle(availableDays(ctx, lowUser, PREVIOUS));
  if (gap < 2000) {
    add(highUser, 'mr_diy', 2000, rng.pick(availableDays(ctx, highUser, PREVIOUS)));
    gap += 2000;
  }
  const chunks = Math.ceil(gap / 48000);
  for (let i = 0; i < chunks; i++) {
    const amount = Math.floor(gap / chunks) + (i === 0 ? gap % chunks : 0);
    add(lowUser, 'ikea', amount, days[i % days.length] as number);
  }
}

/** Fixes times, dedup keys (unique per user: the phone has a UNIQUE index), ids and rows. */
export function finalizePayments(ctx: Ctx, byUser: Map<string, Draft[]>): GeneratedPayment[] {
  const out: GeneratedPayment[] = [];
  const latest = ctx.now - LATEST_PAYMENT_GAP_MS;
  for (const u of ctx.users.values()) {
    const username = u.persona.username;
    const rng = Rng.derive(SEED, `${username}|finalize`);
    const drafts = [...(byUser.get(username) ?? [])].sort(
      (x, y) => x.paidAt - y.paidAt || x.label.localeCompare(y.label) || x.amount - y.amount,
    );
    const seen = new Set<string>();
    for (const d of drafts) {
      const amount = toMoney(d.amount);
      const pkg = d.template ? APP_PACKAGES[d.template.app] : null;
      let paidAt = Math.min(d.paidAt, latest);
      // BR-DUP-02 keys must be unique per user: move a colliding payment to the next bucket.
      if (pkg !== null) {
        for (let i = 0; seen.has(dedupKey(pkg, amount, paidAt)); i++) {
          paidAt += (paidAt + 31 * MINUTE_MS <= latest ? 31 : -31) * MINUTE_MS;
          if (i > 20) throw new Error(`${username}: cannot place ${d.label}`);
        }
      }
      const clientUpdated = Math.min(paidAt + rng.int(1, 180) * MINUTE_MS + rng.int(0, 59) * 1000, ctx.now - 30 * MINUTE_MS);
      const id = uuidV7(clientUpdated, rng);
      const dk = pkg !== null ? dedupKey(pkg, amount, paidAt) : manualDedupKey(id);
      seen.add(dk);
      const text = draftText(d);
      const name = cleanName(draftName(d)) ?? '';
      const key = counterpartyKey(name);
      const cls = classify({ rawName: name, kind: d.template?.kind ?? null });
      const own = d.forceOwnTransfer || isOwnTransfer(text, key, u.myAccountKeys);
      const type = d.template?.type ?? 'spent';
      const cat = own || d.categoryRef === null ? null : resolveCategory(u, d.categoryRef);
      if (cat !== null && cat.type !== type) throw new Error(`${username} ${d.label}: category ${cat.id} is not ${type}`);
      const iso = new Date(clientUpdated).toISOString();
      const row: PaymentRow = {
        id,
        user_id: u.row.id,
        amount,
        currency: 'MYR',
        type,
        own_transfer: own,
        counterparty_name: name,
        counterparty_key: key,
        counterparty_class: cls,
        category_id: cat?.id ?? null,
        note: null,
        paid_at: new Date(paidAt).toISOString(),
        source: d.template ? 'notification' : 'manual',
        source_package: pkg,
        raw_notification_text: text,
        notification_key: pkg ? `0|${pkg}|${rng.int(1000, 99999)}|null|10${rng.int(100, 999)}` : null,
        dedup_key: dk,
        capture_format: d.template?.format ?? 'known',
        edited: d.edited,
        hidden_from_leaderboards: d.hidden,
        client_updated_at: iso,
        device_id: u.deviceId,
        version: 1,
        deleted_at: null,
        created_at: iso,
        updated_at: iso,
      };
      out.push({
        row,
        meta: {
          username,
          label: d.label,
          businessId: d.businessId,
          personName: d.personName,
          categoryRef: own ? null : d.categoryRef,
          paidAtMs: paidAt,
          amountSen: d.amount,
          monthIndex: ctx.months.findIndex((mm) => paidAt >= mytTime(mm, 1) && paidAt < mytTime(mm, 1) + daysInMonth(mm) * DAY_MS),
        },
      });
    }
  }
  return out;
}
