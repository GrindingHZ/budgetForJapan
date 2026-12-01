/**
 * TR-SEED-04: each persona exists in the Clerk development instance as
 * <username>+clerk_test@example.com (test mode accepts the code 424242). Find by email, or
 * create through the Clerk Backend API. Returns username -> Clerk user id.
 */

export interface FetchResponse {
  ok: boolean;
  status: number;
  json(): Promise<unknown>;
  text(): Promise<string>;
}

export type FetchLike = (
  url: string,
  init?: { method?: string; headers?: Record<string, string>; body?: string },
) => Promise<FetchResponse>;

export interface ClerkPersona {
  username: string;
  displayName: string;
  email: string;
}

export const DEFAULT_CLERK_API_URL = 'https://api.clerk.com/v1';

export class ClerkError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
    this.name = 'ClerkError';
  }
}

async function call(fetchImpl: FetchLike, url: string, secret: string, method: string, body?: unknown): Promise<unknown> {
  const res = await fetchImpl(url, {
    method,
    headers: { Authorization: `Bearer ${secret}`, 'Content-Type': 'application/json' },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  if (!res.ok) {
    const text = await res.text();
    throw new ClerkError(res.status, `${method} ${url.replace(/\?.*$/, '')} -> ${res.status}: ${text.slice(0, 300)}`);
  }
  return res.json();
}

function idOf(v: unknown): string | null {
  if (typeof v !== 'object' || v === null) return null;
  const id = (v as { id?: unknown }).id;
  return typeof id === 'string' ? id : null;
}

export async function ensureClerkUsers(
  personas: readonly ClerkPersona[],
  secret: string,
  fetchImpl: FetchLike,
  apiUrl = DEFAULT_CLERK_API_URL,
): Promise<Map<string, string>> {
  const out = new Map<string, string>();
  for (const p of personas) {
    const found = await call(
      fetchImpl,
      `${apiUrl}/users?email_address=${encodeURIComponent(p.email)}&limit=1`,
      secret,
      'GET',
    );
    const existing = Array.isArray(found) ? idOf(found[0]) : null;
    if (existing) {
      out.set(p.username, existing);
      continue;
    }
    const base = {
      email_address: [p.email],
      first_name: p.displayName,
      external_id: `seed_${p.username}`,
      skip_password_requirement: true,
    };
    let created: unknown;
    try {
      created = await call(fetchImpl, `${apiUrl}/users`, secret, 'POST', base);
    } catch (err) {
      // Instances that require a username: Clerk usernames take letters, digits, "-" and "_".
      if (!(err instanceof ClerkError) || err.status !== 422 || !/username/i.test(err.message)) throw err;
      created = await call(fetchImpl, `${apiUrl}/users`, secret, 'POST', {
        ...base,
        username: p.username.replace(/\./g, '_'),
      });
    }
    const id = idOf(created);
    if (!id) throw new Error(`Clerk returned no id for ${p.email}`);
    out.set(p.username, id);
  }
  return out;
}
