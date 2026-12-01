import type { Persona, SeedData } from '../data/types.js';
import { DEFAULT_CATEGORIES, DEFAULTS_SEEDED_AT_MS, SERVER_DEVICE_ID } from '../rules/categories.js';
import { cleanName, counterpartyKey } from '../rules/counterparty.js';
import { Rng, SEED } from '../rules/prng.js';
import { DAY_MS, HOUR_MS, MINUTE_MS } from '../rules/time.js';
import { uuidV7 } from '../rules/uuid.js';
import { startOfMytDay, type Ctx, type UserCtx } from './context.js';
import type {
  CategoryRow, MyAccountRow, NotificationSettingRow, PlanTargetRow, UserRow,
} from './model.js';

/** Friend codes avoid look-alike characters (services/api users.rules.ts). */
export const FRIEND_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export const CONSENT_VERSION = '1';
export const NOTIFICATION_EVENTS = [
  'friend_request_received', 'friend_request_accepted', 'join_request', 'join_approved',
  'new_post', 'reaction', 'insight_ready',
] as const;

export function emailOf(username: string): string {
  return `${username}+clerk_test@example.com`;
}

export function deviceIdOf(username: string): string {
  return `seed-${username}`;
}

const iso = (ms: number) => new Date(ms).toISOString();

function syncedCols(ms: number, deviceId: string) {
  return {
    client_updated_at: iso(ms),
    device_id: deviceId,
    version: 1,
    deleted_at: null,
    created_at: iso(ms),
    updated_at: iso(ms),
  };
}

function buildUser(ctx: Ctx, p: Persona, usedCodes: Set<string>): UserCtx {
  const rng = Rng.derive(SEED, `user|${p.username}`);
  const createdMs = startOfMytDay(ctx.now - p.createdDaysAgo * DAY_MS) + rng.int(9, 22) * HOUR_MS + rng.int(0, 59) * MINUTE_MS;
  const id = uuidV7(createdMs, rng);
  let code: string;
  do {
    code = '';
    for (let i = 0; i < 8; i++) code += FRIEND_CODE_ALPHABET[rng.index(FRIEND_CODE_ALPHABET.length)];
  } while (usedCodes.has(code));
  usedCodes.add(code);
  const row: UserRow = {
    id,
    clerk_user_id: `seed_${p.username}`,
    email: emailOf(p.username),
    username: p.username,
    display_name: p.displayName,
    username_changed_at: null,
    previous_username: null,
    consent_version: CONSENT_VERSION,
    consent_at: iso(createdMs + 2 * MINUTE_MS),
    friend_code: code,
    deletion_requested_at: null,
    status: 'active',
    created_at: iso(createdMs),
    updated_at: iso(createdMs + 2 * MINUTE_MS),
  };
  const deviceId = deviceIdOf(p.username);
  const categories = new Map<string, CategoryRow>();
  for (const d of DEFAULT_CATEGORIES) {
    // Same as CategoriesService.ensureDefaults: epoch updatedAt, device "server".
    categories.set(d.id, {
      user_id: id,
      id: d.id,
      name: d.name,
      type: d.type,
      bucket: d.bucket,
      counts_as_income: d.countsAsIncome,
      canonical_id: d.id,
      color_hex: d.colorHex,
      is_default: true,
      archived: false,
      sort_order: d.sortOrder,
      client_updated_at: iso(DEFAULTS_SEEDED_AT_MS),
      device_id: SERVER_DEVICE_ID,
      version: 1,
      deleted_at: null,
      created_at: iso(createdMs),
      updated_at: iso(createdMs),
    });
  }
  p.customCategories.forEach((c, i) => {
    const at = createdMs + (i + 1) * HOUR_MS + rng.int(0, 59) * MINUTE_MS;
    const row: CategoryRow = {
      user_id: id,
      id: uuidV7(at, rng),
      name: c.name,
      type: c.type,
      bucket: c.bucket,
      counts_as_income: false,
      // BR-CAT-04: "Works like" gives the category a canonical id; without it it is personal.
      canonical_id: c.worksLike,
      color_hex: c.color,
      is_default: false,
      archived: false,
      sort_order: DEFAULT_CATEGORIES.length + i,
      ...syncedCols(at, deviceId),
    };
    categories.set(row.id, row);
    categories.set(`@${c.ref}`, row);
  });
  return {
    persona: p,
    row,
    createdMs,
    deviceId,
    last4: rng.int(1000, 9999).toString(),
    categories,
    myAccountKeys: new Set(p.myAccounts.map((n) => counterpartyKey(cleanName(n)))),
  };
}

export function buildUsers(ctx: Ctx, data: SeedData): void {
  const used = new Set<string>();
  for (const p of data.personas) ctx.users.set(p.username, buildUser(ctx, p, used));
}

export function userRows(ctx: Ctx): {
  users: UserRow[];
  categories: CategoryRow[];
  plan_targets: PlanTargetRow[];
  my_accounts: MyAccountRow[];
  notification_settings: NotificationSettingRow[];
} {
  const users: UserRow[] = [];
  const categories: CategoryRow[] = [];
  const plan_targets: PlanTargetRow[] = [];
  const my_accounts: MyAccountRow[] = [];
  const notification_settings: NotificationSettingRow[] = [];
  for (const u of ctx.users.values()) {
    const rng = Rng.derive(SEED, `settings|${u.persona.username}`);
    users.push(u.row);
    const seen = new Set<string>();
    for (const [k, c] of u.categories) {
      if (k.startsWith('@') || seen.has(c.id)) continue;
      seen.add(c.id);
      categories.push(c);
    }
    const planAt = u.createdMs + 10 * MINUTE_MS;
    plan_targets.push({
      user_id: u.row.id,
      id: 'plan',
      needs_pct: u.persona.plan.needs,
      wants_pct: u.persona.plan.wants,
      savings_pct: u.persona.plan.savings,
      ...syncedCols(planAt, u.deviceId),
    });
    u.persona.myAccounts.forEach((name, i) => {
      const at = u.createdMs + (15 + i) * MINUTE_MS;
      my_accounts.push({
        user_id: u.row.id,
        id: uuidV7(at, rng),
        counterparty_key: counterpartyKey(cleanName(name)),
        label: name,
        ...syncedCols(at, u.deviceId),
      });
    });
    for (const event of NOTIFICATION_EVENTS) {
      notification_settings.push({
        user_id: u.row.id,
        event,
        enabled: true,
        created_at: u.row.created_at,
        updated_at: u.row.created_at,
      });
    }
  }
  return { users, categories, plan_targets, my_accounts, notification_settings };
}
