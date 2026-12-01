import { formatGrouped } from '../rules/money.js';
import type { MonthRef } from '../rules/time.js';
import { CROWD_KEYS } from './checks.js';
import type { Snapshot } from './model.js';
import { Queries } from './queries.js';
import { parseInstant } from '../rules/time.js';

function table(rows: string[][]): string {
  const widths = rows[0]?.map((_, i) => Math.max(...rows.map((r) => (r[i] ?? '').length))) ?? [];
  const line = (r: string[]) => r.map((c, i) => (i === 0 ? c.padEnd(widths[i] ?? 0) : c.padStart(widths[i] ?? 0))).join('  ');
  const sep = widths.map((w) => '-'.repeat(w)).join('  ');
  return [line(rows[0] ?? []), sep, ...rows.slice(1).map(line)].join('\n');
}

/** Human summary: users, payments per persona and month, groups, leaderboards, crowd, posts. */
export function summarize(s: Snapshot): string {
  const t = s.tables;
  const q = new Queries(t, parseInstant(s.meta.now));
  const months: MonthRef[] = s.meta.months.map((k) => {
    const [y, m] = k.split('-').map(Number) as [number, number];
    return { year: y, month: m };
  });
  const out: string[] = [];
  out.push(`BoLui seed  now=${s.meta.now}  months=${s.meta.months.join(', ')} (first is the lead-in month)`);
  out.push('');
  const header = ['persona', 'display name', ...s.meta.months, 'total', 'groups', 'friends', 'posts'];
  const rows = [header];
  const friendCount = (id: string) => t.friendships.filter((f) => f.user_a_id === id || f.user_b_id === id).length;
  for (const u of t.users) {
    const ps = t.payments.filter((p) => p.user_id === u.id);
    rows.push([
      u.username,
      u.display_name,
      ...months.map((m) => ps.filter((p) => q.inMonth(p, m)).length.toString()),
      ps.length.toString(),
      t.group_members.filter((g) => g.user_id === u.id).length.toString(),
      friendCount(u.id).toString(),
      t.posts.filter((p) => p.author_id === u.id).length.toString(),
    ]);
  }
  out.push(table(rows));
  out.push('');
  out.push(`Rows: ${Object.entries(t).map(([k, v]) => `${k}=${v.length}`).join(', ')}, photos=${s.photos.length}`);
  out.push('');
  const groupRows = [['group', 'code', 'members', 'owner']];
  for (const g of t.groups) {
    groupRows.push([g.name, g.code, q.groupMembers(g.name).length.toString(), t.users.find((u) => u.id === g.owner_id)?.username ?? '?']);
  }
  out.push(table(groupRows));
  out.push('');
  const cur = months[3] as MonthRef;
  const prev = months[2] as MonthRef;
  for (const [label, m] of [['previous month', prev], ['current month', cur]] as const) {
    const lb = q.leaderboard('Office Lunch', m);
    out.push(`Office Lunch, ${label}: ${lb.ranked.map((r) => `${r.rank}. ${r.username} RM ${formatGrouped(r.total)}`).join(' | ')}${lb.unranked.length ? ` | unranked: ${lb.unranked.join(', ')}` : ''}`);
  }
  const um = q.leaderboard('UM Gang', cur);
  out.push(`UM Gang, current month: ranked ${um.ranked.map((r) => r.username).join(', ') || '-'}; unranked ${um.unranked.join(', ') || '-'}`);
  out.push('');
  out.push(`Crowd directory: ${t.crowd_directory.length} rows from ${t.crowd_votes.length} votes`);
  for (const { key } of CROWD_KEYS) {
    const r = q.crowd(key, 'spent');
    out.push(`  ${key}: picked ${r.pickedCanonicalId ?? '-'} (${r.voters} voters)`);
  }
  return out.join('\n');
}
