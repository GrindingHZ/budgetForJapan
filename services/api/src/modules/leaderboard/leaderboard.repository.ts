import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { DEFAULT_CATEGORIES } from '../categories/categories.rules';

export interface LeaderboardRow {
  id: string;
  username: string | null;
  display_name: string;
  avatar_key: string | null;
  ranked: boolean;
  total: string;
}

const DEFAULT_IDS = DEFAULT_CATEGORIES.map((c) => c.id);
const SAVINGS_IDS = DEFAULT_CATEGORIES.filter((c) => c.bucket === 'savings').map((c) => c.id);

@Injectable()
export class LeaderboardRepository {
  constructor(private readonly dataSource: DataSource) {}

  /**
   * Spec 13.7: per current member, whether they have any saved payment in the month (BR-LB-04)
   * and their counted Spent total for the tab (BR-LB-02): not deleted, not own transfer, not
   * hidden from leaderboards, not in a Savings-bucket category. A category tab sums by canonical
   * id (custom categories linked by "Works like…", BR-LB-05). Bounds are MYT months as UTC.
   */
  monthlyTotals(groupId: string, start: Date, end: Date, tab: string): Promise<LeaderboardRow[]> {
    return this.dataSource.query(
      `WITH members AS (
         SELECT u.id, u.username, u.display_name, u.avatar_key FROM group_members gm JOIN users u ON u.id = gm.user_id
          WHERE gm.group_id = $1 AND u.status = 'active'),
       active AS (
         SELECT DISTINCT p.user_id FROM payments p JOIN members m ON m.id = p.user_id
          WHERE p.deleted_at IS NULL AND p.paid_at >= $2 AND p.paid_at < $3),
       spent AS (
         SELECT p.user_id,
                COALESCE(c.canonical_id,
                         CASE WHEN c.is_default THEN c.id END,
                         CASE WHEN c.id IS NULL AND p.category_id = ANY($5::text[]) THEN p.category_id END,
                         CASE WHEN p.category_id IS NULL THEN 'uncategorized' ELSE 'personal' END) AS tab,
                SUM(p.amount) AS total
           FROM payments p JOIN members m ON m.id = p.user_id
           LEFT JOIN categories c ON c.user_id = p.user_id AND c.id = p.category_id
          WHERE p.type = 'spent' AND p.own_transfer = false AND p.hidden_from_leaderboards = false
            AND p.deleted_at IS NULL AND p.paid_at >= $2 AND p.paid_at < $3
            AND COALESCE(c.bucket,
                         CASE WHEN c.id IS NULL AND p.category_id = ANY($6::text[]) THEN 'savings' END,
                         'none') <> 'savings'
          GROUP BY 1, 2)
       SELECT m.id, m.username, m.display_name, m.avatar_key, (a.user_id IS NOT NULL) AS ranked,
              COALESCE(SUM(s.total) FILTER (WHERE $4 = 'total' OR s.tab = $4), 0)::text AS total
         FROM members m
         LEFT JOIN active a ON a.user_id = m.id
         LEFT JOIN spent s ON s.user_id = m.id
        GROUP BY m.id, m.username, m.display_name, m.avatar_key, a.user_id`,
      [groupId, start, end, tab, DEFAULT_IDS, SAVINGS_IDS],
    );
  }
}
