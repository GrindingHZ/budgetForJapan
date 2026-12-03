import { MigrationInterface, QueryRunner } from 'typeorm';

/** Retired default id → the default it merged into (ADR 0022). */
const RETIRED: [string, string][] = [
  ['housing', 'bills'],
  ['health', 'bills'],
  ['entertainment', 'shopping'],
  ['transfer_out', 'other'],
  ['salary', 'income'],
  ['side_income', 'income'],
  ['gift_in', 'income'],
  ['other_income', 'income'],
  ['repayment', 'refund'],
];

/** Surviving defaults: id, old default name, new name, new sort order. */
const SURVIVING: [string, string, string, number][] = [
  ['food', 'Food & Dining', 'Food', 0],
  ['groceries', 'Groceries', 'Groceries', 1],
  ['transport', 'Transport', 'Transport', 2],
  ['bills', 'Bills & Utilities', 'Bills', 3],
  ['shopping', 'Shopping', 'Shopping', 4],
  ['savings', 'Savings & Investments', 'Savings', 5],
  ['other', 'Other', 'Other', 6],
  ['refund', 'Refund', 'Refunds', 8],
];

const lit = (v: string | number) => (typeof v === 'number' ? String(v) : `'${v}'`);
const values = (rows: (string | number)[][]) =>
  rows.map((r) => `(${r.map(lit).join(', ')})`).join(', ');

const MAP = `(VALUES ${values(RETIRED)}) AS m(old_id, new_id)`;
const RETIRED_IDS = RETIRED.map(([o]) => lit(o)).join(', ');

/**
 * ADR 0022: nine default categories merge into the remaining ones and a new "income".
 * Synced rows keep their client updatedAt (so no newer phone edit loses) and get a new
 * change_seq, so every phone pulls the remapped copy. Not reversible.
 */
export class FewerCategories1764806400000 implements MigrationInterface {
  name = 'FewerCategories1764806400000';

  async up(q: QueryRunner): Promise<void> {
    const bump = `version = version + 1, change_seq = nextval('sync_change_seq'), updated_at = now()`;

    await q.query(
      `UPDATE payments p SET category_id = m.new_id, ${bump}
         FROM ${MAP} WHERE p.category_id = m.old_id`,
    );
    await q.query(
      `UPDATE categories c SET canonical_id = m.new_id, ${bump}
         FROM ${MAP} WHERE c.canonical_id = m.old_id AND c.id <> m.old_id`,
    );

    await q.query(
      `INSERT INTO categories (user_id, id, name, type, bucket, counts_as_income, canonical_id,
         color_hex, is_default, archived, sort_order, client_updated_at, device_id, version)
       SELECT u.id, 'income', 'Income', 'received', NULL, true, 'income', '#13804B', true, false, 7,
         '1970-01-01T00:00:00.000Z', 'server', 1
         FROM users u
       ON CONFLICT (user_id, id) DO NOTHING`,
    );
    await q.query(
      `UPDATE categories c
          SET name = CASE WHEN c.name = d.old_name THEN d.new_name ELSE c.name END,
              sort_order = d.sort_order, ${bump}
         FROM (VALUES ${values(SURVIVING)}) AS d(id, old_name, new_name, sort_order)
        WHERE c.id = d.id AND c.deleted_at IS NULL
          AND ((c.name = d.old_name AND d.old_name <> d.new_name) OR c.sort_order <> d.sort_order)`,
    );
    await q.query(
      `UPDATE categories SET deleted_at = now(), client_updated_at = now(), device_id = 'server',
              ${bump}
        WHERE id IN (${RETIRED_IDS}) AND deleted_at IS NULL`,
    );

    await q.query(
      `UPDATE crowd_votes v SET canonical_id = m.new_id, updated_at = now()
         FROM ${MAP} WHERE v.canonical_id = m.old_id`,
    );
    await q.query(
      `INSERT INTO crowd_directory (counterparty_key, type, canonical_id, votes)
       SELECT d.counterparty_key, d.type, m.new_id, SUM(d.votes)::int
         FROM crowd_directory d JOIN ${MAP} ON d.canonical_id = m.old_id
        GROUP BY d.counterparty_key, d.type, m.new_id
       ON CONFLICT (counterparty_key, type, canonical_id)
       DO UPDATE SET votes = crowd_directory.votes + EXCLUDED.votes, updated_at = now()`,
    );
    await q.query(`DELETE FROM crowd_directory WHERE canonical_id IN (${RETIRED_IDS})`);

    // DropAiCategoryCache removes the table later; the e2e suite runs this step again after it.
    if (await q.hasTable('ai_category_cache')) await q.query(`DELETE FROM ai_category_cache`);

    await q.query(
      `UPDATE posts p SET category_canonical_id = m.new_id, updated_at = now()
         FROM ${MAP} WHERE p.category_canonical_id = m.old_id`,
    );
  }

  async down(): Promise<void> {
    // The merge loses which retired category a row had.
  }
}
