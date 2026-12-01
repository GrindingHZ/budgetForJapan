import { createHash } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { classify, cleanName, counterpartyKey, isOwnTransfer, looksLikeTopUp } from '../src/rules/counterparty.js';
import { dedupKey, manualDedupKey } from '../src/rules/dedup.js';
import { formatGrouped, parseMoney, toMoney } from '../src/rules/money.js';
import { Rng } from '../src/rules/prng.js';
import { isoMyt, mytDate, mytTime } from '../src/rules/time.js';
import { UUID_PATTERN, uuidV7 } from '../src/rules/uuid.js';
import { encodeJpeg, placeholderPhoto } from '../src/io/jpeg.js';
import { refuseClerkReason, refuseReason } from '../src/io/safety.js';
import { ensureClerkUsers, type FetchLike } from '../src/io/clerk.js';

describe('counterparty key (BR-KEY-01), same cases as the phone', () => {
  it('TC-SUG-19 key normalisation', () => {
    expect(counterpartyKey('JAYA GROCER - PUBLIKA')).toBe('jaya grocer');
    expect(counterpartyKey('Jaya Grocer')).toBe('jaya grocer');
    expect(counterpartyKey('CONTOH SDN. BHD.')).toBe('contoh');
  });
  it('accents go, & stays, other punctuation becomes spaces', () => {
    expect(counterpartyKey('Café Sdn. Bhd')).toBe('cafe');
    expect(counterpartyKey('A&W')).toBe('a&w');
    expect(counterpartyKey("MCDONALD'S")).toBe('mcdonald s');
    expect(counterpartyKey('KEDAI.RUNCIT,AMAN')).toBe('kedai runcit aman');
  });
  it('branch names after " - ", " @ ", " | " or "(" are cut', () => {
    expect(counterpartyKey('ZUS COFFEE @ KLCC')).toBe('zus coffee');
    expect(counterpartyKey('ZUS COFFEE | KLCC')).toBe('zus coffee');
    expect(counterpartyKey('A&W (Publika)')).toBe('a&w');
    expect(counterpartyKey('GRAB-EC')).toBe('grab ec');
  });
  it('legal endings go', () => {
    expect(counterpartyKey('MYDIN S/B')).toBe('mydin');
    expect(counterpartyKey('TESCO STORES BHD')).toBe('tesco stores');
    expect(counterpartyKey('MAXIS BERHAD')).toBe('maxis');
    expect(counterpartyKey('KOPI KITA PLT')).toBe('kopi kita');
    expect(counterpartyKey('GREAT EASTERN LIFE ASSURANCE (MALAYSIA) BERHAD')).toBe('great eastern life assurance');
  });
  it('spaces collapse; null and blank give the empty key', () => {
    expect(counterpartyKey('  ALI    BIN   ABU  ')).toBe('ali bin abu');
    expect(counterpartyKey(null)).toBe('');
    expect(counterpartyKey('   ')).toBe('');
  });
  it('BR-CAP-07 cleaning drops card tails and short names', () => {
    expect(cleanName('JAYA GROCER with your Maybank Debit Card ending 3729')).toBe('JAYA GROCER');
    expect(cleanName('x')).toBeNull();
  });
});

describe('counterparty class (BR-KEY-02)', () => {
  it('TC-SUG-20 business, person, unknown, override wins', () => {
    expect(classify({ rawName: 'RESTORAN X', kind: null })).toBe('business');
    expect(classify({ rawName: 'SITI BINTI ALI', kind: null })).toBe('person');
    expect(classify({ rawName: 'AH SENG', kind: null })).toBe('unknown');
    expect(classify({ rawName: 'AH SENG', kind: null, override: 'business' })).toBe('business');
    expect(classify({ rawName: 'RESTORAN X', kind: 'business', override: 'person' })).toBe('person');
  });
  it("the exact rule's kind comes before the words", () => {
    expect(classify({ rawName: 'SITI BINTI ALI', kind: 'business' })).toBe('business');
    expect(classify({ rawName: 'KEDAI SITI', kind: 'person' })).toBe('person');
  });
  it('whole words in any case', () => {
    expect(classify({ rawName: 'Zus Coffee Sdn. Bhd.', kind: null })).toBe('business');
    expect(classify({ rawName: 'kumar a/l muthu', kind: null })).toBe('person');
    expect(classify({ rawName: 'BINTANG JAYA', kind: null })).toBe('unknown');
    expect(classify({ rawName: 'MARTIN LEE', kind: null })).toBe('unknown');
    expect(classify({ rawName: 'KEDAI ALI BIN ABU', kind: null })).toBe('business');
    expect(classify({ rawName: 'KEDAI RUNCIT AH SENG', kind: null })).toBe('business');
  });
});

describe('own transfer (BR-OWN-01)', () => {
  it('top-ups and My accounts keys are own transfers', () => {
    expect(looksLikeTopUp("RM20.00 has been reloaded to your Touch 'n Go eWallet balance.")).toBe(true);
    expect(isOwnTransfer('You have paid RM5.00 to X.', 'tan mei ling', new Set(['tan mei ling']))).toBe(true);
    expect(isOwnTransfer('You have paid RM5.00 to X.', 'x', new Set(['tan mei ling']))).toBe(false);
  });
});

describe('dedup key (BR-DUP-02)', () => {
  it('is sha256 of package|amount|30-minute bucket', () => {
    const t = Date.parse('2026-11-30T01:10:00Z');
    const expected = createHash('sha256').update(`com.maybank2u.life|12.50|${Math.floor(t / 1800000)}`).digest('hex');
    expect(dedupKey('com.maybank2u.life', '12.50', t)).toBe(expected);
    expect(dedupKey('com.maybank2u.life', '12.50', t + 60_000)).toBe(expected);
    expect(dedupKey('com.maybank2u.life', '12.50', t + 30 * 60_000)).not.toBe(expected);
    expect(manualDedupKey('abc')).toBe('manual:abc');
  });
});

describe('money, time, ids', () => {
  it('money is integer sen with 2-decimal strings', () => {
    expect(toMoney(1250)).toBe('12.50');
    expect(toMoney(5)).toBe('0.05');
    expect(parseMoney('4800.00')).toBe(480000);
    expect(formatGrouped(128410)).toBe('1,284.10');
    expect(() => toMoney(0)).toThrow();
  });
  it('MYT boundaries', () => {
    // TC-LB-06: 23:59 MYT on the last day stays in that month.
    const t = mytTime({ year: 2026, month: 10 }, 31, 23, 59);
    expect(new Date(t).toISOString()).toBe('2026-10-31T15:59:00.000Z');
    expect(mytDate(t)).toBe('2026-10-31');
    expect(isoMyt(mytTime({ year: 2026, month: 11 }, 30, 23, 59))).toBe('2026-11-30T23:59:00+08:00');
  });
  it('uuid v7 carries the time and is deterministic', () => {
    const at = Date.parse('2026-11-30T04:00:00Z');
    const a = uuidV7(at, new Rng(42));
    const b = uuidV7(at, new Rng(42));
    expect(a).toBe(b);
    expect(a).toMatch(UUID_PATTERN);
    expect(a[14]).toBe('7');
    expect(parseInt(a.replace(/-/g, '').slice(0, 12), 16)).toBe(at);
  });
  it('the PRNG stream is fixed for seed 42', () => {
    const r = new Rng(42);
    const first = [r.next(), r.next(), r.next()];
    const again = new Rng(42);
    expect([again.next(), again.next(), again.next()]).toEqual(first);
    expect(Rng.derive(42, 'a').next()).not.toBe(Rng.derive(42, 'b').next());
  });
});

describe('placeholder JPEG', () => {
  it('is a baseline JFIF with the right size, same bytes every time', () => {
    const a = placeholderPhoto([250, 200, 120], [200, 80, 60], [255, 255, 255], { x: 400, y: 200, r: 80 });
    const b = placeholderPhoto([250, 200, 120], [200, 80, 60], [255, 255, 255], { x: 400, y: 200, r: 80 });
    expect(Buffer.from(a).equals(Buffer.from(b))).toBe(true);
    expect([a[0], a[1]]).toEqual([0xff, 0xd8]);
    expect([a[a.length - 2], a[a.length - 1]]).toEqual([0xff, 0xd9]);
    const sof = Buffer.from(a).indexOf(Buffer.from([0xff, 0xc0]));
    expect(sof).toBeGreaterThan(0);
    expect((a[sof + 5]! << 8) | a[sof + 6]!).toBe(600);
    expect((a[sof + 7]! << 8) | a[sof + 8]!).toBe(800);
    expect(a.length).toBeLessThan(5 * 1024 * 1024);
  });
  it('rejects sizes that are not multiples of 8', () => {
    expect(() => encodeJpeg(10, 8, () => [0, 0, 0])).toThrow();
  });
});

describe('safety', () => {
  it('refuses production and non-local databases unless --force', () => {
    expect(refuseReason({ nodeEnv: 'development', databaseUrl: 'postgres://bolui:bolui@localhost:5433/bolui', force: false })).toBeNull();
    expect(refuseReason({ nodeEnv: undefined, databaseUrl: 'postgres://bolui:bolui@postgres:5432/bolui', force: false })).toBeNull();
    expect(refuseReason({ nodeEnv: undefined, databaseUrl: 'postgres://u:p@127.0.0.1/bolui', force: false })).toBeNull();
    expect(refuseReason({ nodeEnv: 'production', databaseUrl: 'postgres://bolui:bolui@localhost:5433/bolui', force: false })).toMatch(/production/);
    expect(refuseReason({ nodeEnv: 'development', databaseUrl: 'postgres://u:p@db.example.rds.amazonaws.com/bolui', force: false })).toMatch(/not local/);
    expect(refuseReason({ nodeEnv: 'production', databaseUrl: 'postgres://u:p@db.example.com/bolui', force: true })).toBeNull();
  });
  it('accepts only a development Clerk key unless --force', () => {
    expect(refuseClerkReason('sk_test_abc', false)).toBeNull();
    expect(refuseClerkReason('sk_live_abc', false)).toMatch(/development/);
    expect(refuseClerkReason('sk_live_abc', true)).toBeNull();
  });
});

describe('Clerk users (TR-SEED-04)', () => {
  const json = (status: number, body: unknown) => ({
    ok: status < 400,
    status,
    json: async () => body,
    text: async () => JSON.stringify(body),
  });

  it('finds existing users by email and creates missing ones', async () => {
    const calls: { url: string; method: string; body?: string }[] = [];
    const fetchImpl: FetchLike = async (url, init) => {
      calls.push({ url, method: init?.method ?? 'GET', ...(init?.body ? { body: init.body } : {}) });
      expect(init?.headers?.['Authorization']).toBe('Bearer sk_test_x');
      if (url.includes('meiling%2Bclerk_test')) return json(200, [{ id: 'user_existing' }]);
      if (init?.method === 'GET') return json(200, []);
      return json(200, { id: 'user_new' });
    };
    const ids = await ensureClerkUsers(
      [
        { username: 'meiling', displayName: 'Mei Ling', email: 'meiling+clerk_test@example.com' },
        { username: 'kev.new', displayName: 'Kevin', email: 'kev.new+clerk_test@example.com' },
      ],
      'sk_test_x',
      fetchImpl,
      'https://clerk.test/v1',
    );
    expect(ids.get('meiling')).toBe('user_existing');
    expect(ids.get('kev.new')).toBe('user_new');
    const post = calls.find((c) => c.method === 'POST');
    expect(JSON.parse(post?.body ?? '{}')).toMatchObject({ email_address: ['kev.new+clerk_test@example.com'], first_name: 'Kevin' });
  });

  it('retries with a Clerk-safe username when the instance requires one', async () => {
    let posts = 0;
    const fetchImpl: FetchLike = async (_url, init) => {
      if (init?.method === 'GET') return json(200, []);
      posts++;
      const body = JSON.parse(init?.body ?? '{}') as { username?: string };
      if (!body.username) return json(422, { errors: [{ message: 'username is required' }] });
      expect(body.username).toBe('kev_new');
      return json(200, { id: 'user_k' });
    };
    const ids = await ensureClerkUsers([{ username: 'kev.new', displayName: 'Kevin', email: 'kev.new+clerk_test@example.com' }], 'sk_test_x', fetchImpl);
    expect(ids.get('kev.new')).toBe('user_k');
    expect(posts).toBe(2);
  });

  it('fails loudly on other errors', async () => {
    const fetchImpl: FetchLike = async () => json(401, { errors: [{ message: 'bad key' }] });
    await expect(ensureClerkUsers([{ username: 'a.b', displayName: 'A', email: 'a@x' }], 'sk_test_x', fetchImpl)).rejects.toThrow(/401/);
  });
});
