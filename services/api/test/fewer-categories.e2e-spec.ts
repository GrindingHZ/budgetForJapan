import { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { DataSource } from 'typeorm';
import { FewerCategories1764806400000 } from '../src/database/migrations/1764806400000-FewerCategories';
import { api, consentedUser, startApp } from './helpers/app';
import { paymentData, upsert, uuidv7 } from './helpers/sync';

describe('ADR 0022: fewer default categories', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterAll(async () => app.close());

  const insertPayment = async (userId: string, type: string, categoryId: string, key: string) => {
    const id = randomUUID();
    await ds.query(
      `INSERT INTO payments (id, user_id, amount, type, counterparty_name, counterparty_key,
         counterparty_class, category_id, paid_at, source, dedup_key, capture_format,
         client_updated_at, device_id)
       VALUES ($1, $2, '10.00', $3, $4, $4, 'business', $5, now(), 'manual', $6, 'known',
         '2026-11-01T00:00:00Z', 'phone-1')`,
      [id, userId, type, key, categoryId, `manual:${id}`],
    );
    return id;
  };

  const oldDefault = (
    userId: string,
    id: string,
    name: string,
    type: string,
    bucket: string | null,
  ) =>
    ds.query(
      `INSERT INTO categories (user_id, id, name, type, bucket, counts_as_income, canonical_id,
         color_hex, is_default, sort_order, client_updated_at, device_id)
       VALUES ($1, $2, $3, $4, $5, $6, $2, '#546E7A', true, 20, '1970-01-01T00:00:00Z', 'server')`,
      [userId, id, name, type, bucket, type === 'received'],
    );

  it('remaps payments, categories, crowd counts and posts; keeps renamed names', async () => {
    const { id: userId } = await consentedUser(app, 'fc');
    const key = `manna dossirak ${Date.now()}`;

    // The account as an older server left it.
    await ds.query(`DELETE FROM categories WHERE user_id = $1 AND id = 'income'`, [userId]);
    await oldDefault(userId, 'salary', 'Gaji', 'received', null);
    await oldDefault(userId, 'housing', 'Rent & Housing', 'spent', 'needs');
    await oldDefault(userId, 'repayment', 'Repayment from people', 'received', null);
    await ds.query(
      `UPDATE categories SET name = CASE id WHEN 'food' THEN 'Food & Dining'
         WHEN 'bills' THEN 'My Bills' WHEN 'refund' THEN 'Refund' END
       WHERE user_id = $1 AND id IN ('food', 'bills', 'refund')`,
      [userId],
    );
    const customId = uuidv7();
    await ds.query(
      `INSERT INTO categories (user_id, id, name, type, bucket, canonical_id, color_hex,
         client_updated_at, device_id)
       VALUES ($1, $2, 'Movies', 'spent', 'wants', 'entertainment', '#6E9A12',
         '2026-11-01T00:00:00Z', 'phone-1')`,
      [userId, customId],
    );
    const salaryPay = await insertPayment(userId, 'received', 'salary', key);
    const housingPay = await insertPayment(userId, 'spent', 'housing', key);
    const repayPay = await insertPayment(userId, 'received', 'repayment', key);
    const groceriesPay = await insertPayment(userId, 'spent', 'groceries', key);
    const [{ change_seq: seqBefore }] = await ds.query(
      `SELECT change_seq FROM payments WHERE id = $1`,
      [salaryPay],
    );

    await ds.query(
      `INSERT INTO crowd_votes (voter_hash, counterparty_key, type, canonical_id)
       VALUES ('v1', $1, 'received', 'salary'), ('v2', $1, 'received', 'gift_in'),
              ('v3', $1, 'spent', 'entertainment')`,
      [key],
    );
    await ds.query(
      `INSERT INTO crowd_directory (counterparty_key, type, canonical_id, votes)
       VALUES ($1, 'received', 'salary', 2), ($1, 'received', 'gift_in', 3),
              ($1, 'received', 'income', 1), ($1, 'spent', 'entertainment', 4)`,
      [key],
    );
    await ds.query(
      `INSERT INTO ai_category_cache (counterparty_key, type, canonical_id, confidence, model)
       VALUES ($1, 'spent', 'other', 0.3, 'fake')`,
      [key],
    );
    const postId = randomUUID();
    await ds.query(
      `INSERT INTO posts (id, author_id, amount, type, counterparty_name, category_name,
         category_canonical_id, paid_on)
       VALUES ($1, $2, '10.00', 'spent', 'Cinema', 'Entertainment', 'entertainment', '2026-11-01')`,
      [postId, userId],
    );

    const qr = ds.createQueryRunner();
    try {
      await new FewerCategories1764806400000().up(qr);
    } finally {
      await qr.release();
    }

    const pays: { id: string; category_id: string; change_seq: string; client_updated_at: Date }[] =
      await ds.query(
        `SELECT id, category_id, change_seq, client_updated_at FROM payments WHERE user_id = $1`,
        [userId],
      );
    const cat = (id: string) => pays.find((p) => p.id === id)!;
    expect(cat(salaryPay).category_id).toBe('income');
    expect(cat(housingPay).category_id).toBe('bills');
    expect(cat(repayPay).category_id).toBe('refund');
    expect(cat(groceriesPay).category_id).toBe('groceries');
    // A new change_seq so phones pull it; the client time is kept so no newer edit loses.
    expect(BigInt(cat(salaryPay).change_seq)).toBeGreaterThan(BigInt(seqBefore));
    expect(cat(salaryPay).client_updated_at.toISOString()).toBe('2026-11-01T00:00:00.000Z');

    const cats: {
      id: string;
      name: string;
      canonical_id: string;
      deleted_at: Date | null;
      sort_order: number;
    }[] = await ds.query(
      `SELECT id, name, canonical_id, deleted_at, sort_order FROM categories WHERE user_id = $1`,
      [userId],
    );
    const live = cats.filter((c) => c.deleted_at === null);
    expect(
      live
        .filter((c) => c.id !== customId)
        .sort((a, b) => a.sort_order - b.sort_order)
        .map((c) => [c.id, c.name]),
    ).toEqual([
      ['food', 'Food'],
      ['groceries', 'Groceries'],
      ['transport', 'Transport'],
      ['bills', 'My Bills'],
      ['shopping', 'Shopping'],
      ['savings', 'Savings'],
      ['other', 'Other'],
      ['income', 'Income'],
      ['refund', 'Refunds'],
    ]);
    expect(live.find((c) => c.id === customId)?.canonical_id).toBe('shopping');
    expect(
      cats
        .filter((c) => c.deleted_at !== null)
        .map((c) => c.id)
        .sort(),
    ).toEqual(['housing', 'repayment', 'salary']);

    const votes = await ds.query(
      `SELECT voter_hash, canonical_id FROM crowd_votes WHERE counterparty_key = $1
        ORDER BY voter_hash`,
      [key],
    );
    expect(votes.map((v: { canonical_id: string }) => v.canonical_id)).toEqual([
      'income',
      'income',
      'shopping',
    ]);
    const dir = await ds.query(
      `SELECT type, canonical_id, votes FROM crowd_directory WHERE counterparty_key = $1
        ORDER BY type, canonical_id`,
      [key],
    );
    expect(dir).toEqual([
      { type: 'received', canonical_id: 'income', votes: 6 },
      { type: 'spent', canonical_id: 'shopping', votes: 4 },
    ]);
    expect(await ds.query(`SELECT 1 FROM ai_category_cache`)).toEqual([]);
    const [post] = await ds.query(`SELECT category_canonical_id FROM posts WHERE id = $1`, [
      postId,
    ]);
    expect(post.category_canonical_id).toBe('shopping');
  });

  it('an older app that still sends retired ids is mapped, not rejected', async () => {
    const { username, id: userId } = await consentedUser(app, 'fc');
    const paymentId = uuidv7();
    const customId = uuidv7();
    const res = await api(app, username)
      .post('/v1/sync/push')
      .send({
        deviceId: 'old-phone',
        changes: [
          upsert(
            'payment',
            paymentId,
            paymentData({ type: 'received', categoryId: 'gift_in', counterpartyKey: 'ah seng' }),
          ),
          upsert('category', customId, {
            name: 'Rent',
            type: 'spent',
            bucket: 'needs',
            countsAsIncome: false,
            canonicalId: 'housing',
            colorHex: '#8D6E63',
            isDefault: false,
            archived: false,
            sortOrder: 20,
          }),
        ],
      })
      .expect(200);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual([
      'applied',
      'applied',
    ]);
    const [p] = await ds.query(`SELECT category_id FROM payments WHERE id = $1`, [paymentId]);
    expect(p.category_id).toBe('income');
    const [c] = await ds.query(
      `SELECT canonical_id FROM categories WHERE user_id = $1 AND id = $2`,
      [userId, customId],
    );
    expect(c.canonical_id).toBe('bills');
  });
});
