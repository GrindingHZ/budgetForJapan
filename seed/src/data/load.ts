import { readFileSync, readdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parse } from 'yaml';
import { getDefaultCategory } from '../rules/categories.js';
import { parseMoney, type Sen } from '../rules/money.js';
import { TEMPLATES } from '../rules/templates.js';
import type {
  AmountSpec, Business, CustomCategorySpec, FriendsSpec, GroupSpec, Persona, PersonaItem,
  PostSpec, Schedule, SeedData, Weighted,
} from './types.js';

/** Order of the personas: the table in spec 15.4. */
export const PERSONA_ORDER = [
  'aiman.k', 'meiling', 'raj.k', 'nurul.h', 'danieltan', 'siti.a', 'hafiz.r', 'weijie',
  'farah.saves', 'kev.new',
] as const;

export const SEED_ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

type Obj = Record<string, unknown>;

class DataError extends Error {
  constructor(where: string, message: string) {
    super(`${where}: ${message}`);
    this.name = 'DataError';
  }
}

function obj(v: unknown, where: string): Obj {
  if (typeof v !== 'object' || v === null || Array.isArray(v)) throw new DataError(where, 'expected a mapping');
  return v as Obj;
}
function str(o: Obj, k: string, where: string): string {
  const v = o[k];
  if (typeof v !== 'string' || v.length === 0) throw new DataError(where, `"${k}" must be a non-empty string`);
  return v;
}
function optStr(o: Obj, k: string, where: string): string | null {
  return o[k] === undefined || o[k] === null ? null : str(o, k, where);
}
function int(o: Obj, k: string, where: string): number {
  const v = o[k];
  if (typeof v !== 'number' || !Number.isInteger(v)) throw new DataError(where, `"${k}" must be an integer`);
  return v;
}
function optInt(o: Obj, k: string, where: string): number | null {
  return o[k] === undefined || o[k] === null ? null : int(o, k, where);
}
function bool(o: Obj, k: string, where: string, fallback = false): boolean {
  const v = o[k];
  if (v === undefined) return fallback;
  if (typeof v !== 'boolean') throw new DataError(where, `"${k}" must be true or false`);
  return v;
}
function list(o: Obj, k: string, where: string): unknown[] {
  const v = o[k];
  if (!Array.isArray(v)) throw new DataError(where, `"${k}" must be a list`);
  return v;
}
function money(v: unknown, where: string): Sen {
  if (typeof v !== 'string') throw new DataError(where, `money must be a quoted string like "12.50", got ${String(v)}`);
  return parseMoney(v);
}
function pair(o: Obj, k: string, where: string): [number, number] {
  const v = list(o, k, where);
  if (v.length !== 2 || !v.every((x) => typeof x === 'number')) throw new DataError(where, `"${k}" must be [a, b]`);
  const [a, b] = v as [number, number];
  if (b < a) throw new DataError(where, `"${k}" must be ascending`);
  return [a, b];
}
function weights(v: unknown, where: string): Weighted<string>[] {
  const o = obj(v, where);
  const out = Object.entries(o).map(([value, weight]) => {
    if (typeof weight !== 'number' || weight <= 0) throw new DataError(where, `weight of ${value} must be > 0`);
    return { value, weight };
  });
  if (out.length === 0) throw new DataError(where, 'needs at least one entry');
  return out;
}
function template(id: string, where: string): string {
  if (!TEMPLATES[id]) throw new DataError(where, `unknown template "${id}"`);
  return id;
}

function loadYaml(path: string): unknown {
  return parse(readFileSync(path, 'utf8'));
}

export function loadBusinesses(root = SEED_ROOT): Map<string, Business> {
  const doc = obj(loadYaml(join(root, 'businesses.yaml')), 'businesses.yaml');
  const out = new Map<string, Business>();
  for (const [i, raw] of list(doc, 'businesses', 'businesses.yaml').entries()) {
    const where = `businesses.yaml #${i + 1}`;
    const o = obj(raw, where);
    const id = str(o, 'id', where);
    if (out.has(id)) throw new DataError(where, `duplicate id ${id}`);
    const category = str(o, 'category', where);
    if (getDefaultCategory(category)?.type !== 'spent') throw new DataError(where, `category ${category} is not a Spent default`);
    const prints = list(o, 'prints', where).map((p) => {
      if (typeof p !== 'string' || p.length === 0) throw new DataError(where, 'prints must be strings');
      if (/ah seng/i.test(p)) throw new DataError(where, 'KEDAI RUNCIT AH SENG must have no history (TR-SEED-03)');
      return p;
    });
    if (prints.length === 0) throw new DataError(where, 'needs at least one print');
    const amount = list(o, 'amount', where);
    const min = money(amount[0], where);
    const max = money(amount[1], where);
    if (amount.length !== 2 || max < min) throw new DataError(where, 'amount must be ["min", "max"]');
    const pay = weights(o['pay'], `${where} pay`);
    for (const p of pay) template(p.value, where);
    const cls = str(o, 'class', where);
    if (cls !== 'business' && cls !== 'person' && cls !== 'unknown') throw new DataError(where, 'bad class');
    out.set(id, {
      id,
      name: str(o, 'name', where),
      prints,
      category,
      amount: { min, max },
      step: o['step'] === undefined ? 10 : money(o['step'], where),
      hours: pair(o, 'hours', where),
      pay,
      class: cls,
    });
  }
  return out;
}

function amountSpec(o: Obj, where: string): AmountSpec | null {
  if (o['amounts'] !== undefined) {
    const v = list(o, 'amounts', where);
    if (v.length !== 4) throw new DataError(where, 'amounts needs 4 values (lead-in, -2, -1, current)');
    return { kind: 'perMonth', sen: v.map((x) => money(x, where)) as [Sen, Sen, Sen, Sen] };
  }
  const a = o['amount'];
  if (a === undefined) return null;
  if (Array.isArray(a)) {
    const min = money(a[0], where);
    const max = money(a[1], where);
    if (a.length !== 2 || max < min) throw new DataError(where, 'amount must be ["min", "max"]');
    return { kind: 'range', min, max };
  }
  return { kind: 'fixed', sen: money(a, where) };
}

function schedule(o: Obj, where: string): Schedule {
  const day = optInt(o, 'day', where);
  if (day !== null) {
    if (day < 1 || day > 28) throw new DataError(where, 'day must be 1-28');
    return { kind: 'day', day };
  }
  const [min, max] = pair(o, 'perMonth', where);
  const weekday = optInt(o, 'weekday', where);
  if (weekday !== null && (weekday < 0 || weekday > 6)) throw new DataError(where, 'weekday must be 0-6');
  return { kind: 'perMonth', min, max, weekday, weekdays: bool(o, 'weekdays', where) };
}

function categoryRef(v: unknown, where: string): string | null {
  if (v === null) return null;
  if (typeof v !== 'string') throw new DataError(where, 'category must be a string or null');
  return v;
}

function loadPersona(path: string, businesses: Map<string, Business>): Persona {
  const where0 = path.split('/').pop() ?? path;
  const o = obj(loadYaml(path), where0);
  const username = str(o, 'username', where0);
  if (`${username}.yaml` !== where0) throw new DataError(where0, 'file name must be <username>.yaml');
  const planO = obj(o['plan'], `${where0} plan`);
  const plan = { needs: int(planO, 'needs', where0), wants: int(planO, 'wants', where0), savings: int(planO, 'savings', where0) };
  if (plan.needs + plan.wants + plan.savings !== 100) throw new DataError(where0, 'plan must add up to 100 (BR-BUD-07)');

  const customCategories: CustomCategorySpec[] = list(o, 'customCategories', where0).map((raw, i) => {
    const w = `${where0} customCategories #${i + 1}`;
    const c = obj(raw, w);
    const type = str(c, 'type', w);
    if (type !== 'spent' && type !== 'received') throw new DataError(w, 'type must be spent or received');
    const bucket = optStr(c, 'bucket', w);
    if (type === 'spent' && bucket !== 'needs' && bucket !== 'wants' && bucket !== 'savings') throw new DataError(w, 'spent needs a bucket');
    const worksLike = optStr(c, 'worksLike', w);
    if (worksLike !== null && getDefaultCategory(worksLike)?.type !== type) throw new DataError(w, 'worksLike must be a default of the same type');
    return { ref: str(c, 'ref', w), name: str(c, 'name', w), type, bucket: type === 'spent' ? (bucket as 'needs' | 'wants' | 'savings') : null, worksLike, color: str(c, 'color', w) };
  });
  const refs = new Set(customCategories.map((c) => `@${c.ref}`));
  const checkCategory = (ref: string | null, w: string) => {
    if (ref === null) return;
    if (ref.startsWith('@') ? !refs.has(ref) : !getDefaultCategory(ref)) throw new DataError(w, `unknown category "${ref}"`);
  };

  const items: PersonaItem[] = list(o, 'items', where0).map((raw, i) => {
    const w = `${where0} items #${i + 1}`;
    const it = obj(raw, w);
    let source: PersonaItem['source'];
    if (it['business'] !== undefined) {
      const id = str(it, 'business', w);
      if (!businesses.has(id)) throw new DataError(w, `unknown business ${id}`);
      source = { kind: 'business', businessId: id };
    } else if (it['person'] !== undefined) {
      source = { kind: 'person', name: str(it, 'person', w), template: template(str(it, 'template', w), w) };
    } else if (it['cash'] !== undefined) {
      source = { kind: 'cash', name: str(it, 'cash', w) };
    } else if (it['reload'] === true) {
      source = { kind: 'reload' };
    } else if (it['atm'] === true) {
      source = { kind: 'atm' };
    } else {
      throw new DataError(w, 'needs business, person, cash, reload or atm');
    }
    let categories: (string | null)[];
    if (it['categories'] !== undefined) categories = list(it, 'categories', w).map((c) => categoryRef(c, w));
    else if (it['category'] !== undefined) categories = [categoryRef(it['category'], w)];
    else if (source.kind === 'business') categories = [(businesses.get(source.businessId) as Business).category];
    else if (source.kind === 'reload' || source.kind === 'atm') categories = [null];
    else throw new DataError(w, 'needs a category');
    for (const c of categories) checkCategory(c, w);
    const noise = it['noise'] === undefined ? [] : weights(it['noise'], `${w} noise`);
    for (const n of noise) checkCategory(n.value, w);
    const mirrorO = it['mirror'] === undefined ? null : obj(it['mirror'], `${w} mirror`);
    const label = source.kind === 'business' ? `business:${source.businessId}` : source.kind === 'person' ? `person:${source.name}` : source.kind === 'cash' ? `cash:${source.name}` : source.kind;
    return {
      label: `${label}#${i}`,
      source,
      schedule: schedule(it, w),
      amount: amountSpec(it, w),
      step: it['step'] === undefined ? null : money(it['step'], w),
      categories,
      noise,
      hidden: typeof it['hidden'] === 'number' ? it['hidden'] : 0,
      hours: it['hours'] === undefined ? null : pair(it, 'hours', w),
      templates: it['templates'] === undefined ? null : weights(it['templates'], `${w} templates`).map((t) => ({ ...t, value: template(t.value, w) })),
      mirror: mirrorO === null ? null : {
        user: str(mirrorO, 'user', w),
        name: str(mirrorO, 'name', w),
        template: template(str(mirrorO, 'template', w), w),
        category: str(mirrorO, 'category', w),
      },
    };
  });
  for (const it of items) {
    if ((it.source.kind === 'person' || it.source.kind === 'cash' || it.source.kind === 'reload' || it.source.kind === 'atm') && it.amount === null) {
      throw new DataError(where0, `${it.label} needs an amount`);
    }
  }

  const posts: PostSpec[] = list(o, 'posts', where0).map((raw, i) => {
    const w = `${where0} posts #${i + 1}`;
    const p = obj(raw, w);
    const m = obj(p['match'], `${w} match`);
    const aud = obj(p['audience'], `${w} audience`);
    const photo = p['photo'] === null || p['photo'] === undefined ? null : obj(p['photo'], `${w} photo`);
    const pick = str(p, 'pick', w);
    if (pick !== 'latest' && pick !== 'largest') throw new DataError(w, 'pick must be latest or largest');
    const groups = list(aud, 'groups', w).map((g) => {
      if (typeof g !== 'string') throw new DataError(w, 'groups must be names');
      return g;
    });
    const friends = bool(aud, 'friends', w);
    if (!friends && groups.length === 0) throw new DataError(w, 'a post needs at least one audience (BR-PST-04)');
    const caption = optStr(p, 'caption', w);
    if (caption !== null && caption.length > 280) throw new DataError(w, 'caption over 280 characters (BR-PST-03)');
    return {
      match: {
        ...(m['business'] !== undefined ? { business: str(m, 'business', w) } : {}),
        ...(m['category'] !== undefined ? { category: str(m, 'category', w) } : {}),
        ...(m['person'] !== undefined ? { person: str(m, 'person', w) } : {}),
      },
      month: int(p, 'month', w),
      pick,
      caption,
      audience: { friends, groups },
      photo: photo === null ? null : { top: str(photo, 'top', w), bottom: str(photo, 'bottom', w), disc: str(photo, 'disc', w) },
    };
  });

  return {
    username,
    displayName: str(o, 'displayName', where0),
    fullName: str(o, 'fullName', where0),
    createdDaysAgo: int(o, 'createdDaysAgo', where0),
    historyDays: optInt(o, 'historyDays', where0),
    skipCurrentMonth: bool(o, 'skipCurrentMonth', where0),
    plan,
    myAccounts: list(o, 'myAccounts', where0).map((n) => {
      if (typeof n !== 'string') throw new DataError(where0, 'myAccounts must be names');
      return n;
    }),
    customCategories,
    items,
    posts,
  };
}

function loadGroups(root: string): GroupSpec[] {
  const doc = obj(loadYaml(join(root, 'groups.yaml')), 'groups.yaml');
  return list(doc, 'groups', 'groups.yaml').map((raw, i) => {
    const w = `groups.yaml #${i + 1}`;
    const g = obj(raw, w);
    const tie = g['tieInPreviousMonth'];
    return {
      name: str(g, 'name', w),
      owner: str(g, 'owner', w),
      createdDaysAgo: int(g, 'createdDaysAgo', w),
      purpose: str(g, 'purpose', w),
      members: list(g, 'members', w).map((m) => {
        const mo = obj(m, w);
        return { user: str(mo, 'user', w), joinedDaysAgo: int(mo, 'joinedDaysAgo', w) };
      }),
      tieInPreviousMonth: Array.isArray(tie) && tie.length === 2 ? [String(tie[0]), String(tie[1])] : null,
    };
  });
}

function loadFriends(root: string): FriendsSpec {
  const doc = obj(loadYaml(join(root, 'friends.yaml')), 'friends.yaml');
  const w = 'friends.yaml';
  return {
    friendships: list(doc, 'friendships', w).map((r) => {
      const o = obj(r, w);
      return { a: str(o, 'a', w), b: str(o, 'b', w), sinceDaysAgo: int(o, 'sinceDaysAgo', w) };
    }),
    requests: list(doc, 'requests', w).map((r) => {
      const o = obj(r, w);
      const status = str(o, 'status', w);
      if (status !== 'pending' && status !== 'declined') throw new DataError(w, 'request status must be pending or declined');
      return { from: str(o, 'from', w), to: str(o, 'to', w), status, createdDaysAgo: int(o, 'createdDaysAgo', w), decidedDaysAgo: optInt(o, 'decidedDaysAgo', w) };
    }),
    blocks: list(doc, 'blocks', w).map((r) => {
      const o = obj(r, w);
      return { blocker: str(o, 'blocker', w), blocked: str(o, 'blocked', w), createdDaysAgo: int(o, 'createdDaysAgo', w) };
    }),
  };
}

export function loadSeedData(root = SEED_ROOT): SeedData {
  const businesses = loadBusinesses(root);
  const dir = join(root, 'personas');
  const files = readdirSync(dir).filter((f) => f.endsWith('.yaml'));
  const byName = new Map(files.map((f) => {
    const p = loadPersona(join(dir, f), businesses);
    return [p.username, p] as const;
  }));
  const personas: Persona[] = [];
  for (const u of PERSONA_ORDER) {
    const p = byName.get(u);
    if (!p) throw new DataError('personas/', `missing ${u}.yaml`);
    personas.push(p);
  }
  if (byName.size !== PERSONA_ORDER.length) throw new DataError('personas/', 'unexpected persona file');
  return { businesses, personas, groups: loadGroups(root), friends: loadFriends(root) };
}
