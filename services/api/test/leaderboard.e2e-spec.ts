import { INestApplication } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { mytMonthOf } from '../src/common/time/time.rules';
import { LeaderboardService } from '../src/modules/leaderboard/leaderboard.service';
import { api, startApp } from './helpers/app';
import { groupWith, socialUser, SocialUser, syncPayments, travel } from './helpers/social';
import { upsert, uuidv7 } from './helpers/sync';

const MONTH = '2026-10';
/** 12:00 MYT on a day of October 2026. */
const oct = (day: number) => `2026-10-${String(day).padStart(2, '0')}T04:00:00.000Z`;

interface Entry {
  user: { id: string; displayName: string };
  rank: number | null;
  ranked: boolean;
  total: string;
  isMe: boolean;
}

describe('Group leaderboard (section 8, TC-LB-*)', () => {
  let app: INestApplication;
  let ds: DataSource;

  beforeAll(async () => {
    ({ app, ds } = await startApp());
  });
  afterEach(() => travel(app, null));
  afterAll(async () => app.close());

  const board = async (u: SocialUser, groupId: string, q = `?month=${MONTH}`) =>
    (await api(app, u.username).get(`/v1/groups/${groupId}/leaderboard${q}`).expect(200)).body as {
      entries: Entry[];
      tabs: { id: string; name: string }[];
      tab: string;
      month: string;
      isCurrentMonth: boolean;
      groupName: string;
    };

  it('TC-LB-01/02: totals 100, 100, 250 → ranks 1, 1, 3 (ties by name); no payment → not ranked', async () => {
    const zed = await socialUser(app, 'lbz', 'Zed');
    const amy = await socialUser(app, 'lba', 'Amy');
    const bob = await socialUser(app, 'lbb', 'Bob');
    const idle = await socialUser(app, 'lbi', 'Idle');
    const g = await groupWith(app, zed, [amy, bob, idle], 'Rankers');
    await syncPayments(app, zed, [{ amount: '100.00', paidAt: oct(3) }]);
    await syncPayments(app, amy, [
      { amount: '60.00', paidAt: oct(4) },
      { amount: '40.00', paidAt: oct(5) },
    ]);
    await syncPayments(app, bob, [{ amount: '250.00', paidAt: oct(6), categoryId: 'shopping' }]);
    // Idle only has a payment in another month.
    await syncPayments(app, idle, [{ amount: '5.00', paidAt: '2026-09-15T04:00:00.000Z' }]);

    const lb = await board(amy, g.id);
    expect(lb).toMatchObject({
      month: MONTH,
      tab: 'total',
      isCurrentMonth: false,
      groupName: 'Rankers',
    });
    expect(lb.entries.map((e) => [e.user.displayName, e.rank, e.total, e.ranked])).toEqual([
      ['Amy', 1, '100.00', true],
      ['Zed', 1, '100.00', true],
      ['Bob', 3, '250.00', true],
      ['Idle', null, '0.00', false],
    ]);
    expect(lb.entries.find((e) => e.isMe)?.user.id).toBe(amy.id);
    expect(lb.tabs.map((t) => t.id)).toEqual([
      'total',
      'food',
      'groceries',
      'transport',
      'bills',
      'housing',
      'health',
      'shopping',
      'entertainment',
      'transfer_out',
      'other',
    ]);
    expect(lb.tabs[0].name).toBe('Total');
    // BR-LB-05: in a category tab, ranked members with RM 0 rank first.
    const shopping = await board(amy, g.id, `?month=${MONTH}&tab=shopping`);
    expect(shopping.entries.map((e) => [e.user.displayName, e.rank, e.total])).toEqual([
      ['Amy', 1, '0.00'],
      ['Zed', 1, '0.00'],
      ['Bob', 3, '250.00'],
      ['Idle', null, '0.00'],
    ]);

    // F10 export for insights.
    expect(await app.get(LeaderboardService).ranksForUser(bob.id, MONTH)).toEqual([
      { groupId: g.id, groupName: 'Rankers', rank: 3, memberCount: 4 },
    ]);
    expect((await app.get(LeaderboardService).ranksForUser(idle.id, MONTH))[0].rank).toBeNull();

    await api(app, amy.username).get(`/v1/groups/${g.id}/leaderboard?month=2026-13`).expect(400);
    await api(app, amy.username).get(`/v1/groups/${g.id}/leaderboard?tab=savings`).expect(400);
    const now = await board(amy, g.id, '');
    expect(now).toMatchObject({ month: mytMonthOf(new Date()), isCurrentMonth: true });
  });

  it('TC-LB-03/04: hidden, Savings-bucket, own-transfer, received and deleted payments are not in the total', async () => {
    const u = await socialUser(app, 'lbh');
    const g = await groupWith(app, u, [], 'Solo');
    const [, , , , , deleted] = await syncPayments(app, u, [
      { amount: '10.00', paidAt: oct(2) },
      { amount: '500.00', paidAt: oct(2), hiddenFromLeaderboards: true },
      { amount: '300.00', paidAt: oct(2), categoryId: 'savings' },
      { amount: '200.00', paidAt: oct(2), ownTransfer: true },
      { amount: '900.00', paidAt: oct(2), type: 'received', categoryId: 'salary' },
      { amount: '40.00', paidAt: oct(2) },
      { amount: '7.00', paidAt: oct(2), categoryId: null },
    ]);
    await api(app, u.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${u.username}`,
        changes: [
          {
            entity: 'payment',
            op: 'delete',
            id: deleted,
            updatedAt: new Date(Date.now() + 1000).toISOString(),
          },
        ],
      })
      .expect(200);
    const lb = await board(u, g.id);
    // 10.00 + 7.00 uncategorized (BR-LB-02).
    expect(lb.entries[0]).toMatchObject({ rank: 1, total: '17.00' });
    const groceries = await board(u, g.id, `?month=${MONTH}&tab=groceries`);
    expect(groceries.entries[0].total).toBe('10.00');
    // Only an own transfer still makes the member "ranked" (any saved payment, BR-LB-04).
    const v = await socialUser(app, 'lbv');
    const g2 = await groupWith(app, v, [], 'Own');
    await syncPayments(app, v, [{ amount: '50.00', paidAt: oct(9), ownTransfer: true }]);
    expect((await board(v, g2.id)).entries[0]).toMatchObject({
      ranked: true,
      rank: 1,
      total: '0.00',
    });
  });

  it('TC-LB-05: a custom category linked to Food counts in the Food tab', async () => {
    const u = await socialUser(app, 'lbc');
    const g = await groupWith(app, u, [], 'Custom');
    const customId = uuidv7();
    const personalId = uuidv7();
    await api(app, u.username)
      .post('/v1/sync/push')
      .send({
        deviceId: `dev-${u.username}`,
        changes: [
          upsert('category', customId, {
            name: 'Mamak',
            type: 'spent',
            bucket: 'wants',
            countsAsIncome: false,
            canonicalId: 'food',
            colorHex: '#AA3300',
            isDefault: false,
            archived: false,
            sortOrder: 20,
          }),
          upsert('category', personalId, {
            name: 'Hobby',
            type: 'spent',
            bucket: 'wants',
            countsAsIncome: false,
            canonicalId: null,
            colorHex: '#AA3301',
            isDefault: false,
            archived: false,
            sortOrder: 21,
          }),
        ],
      })
      .expect(200);
    await syncPayments(app, u, [
      { amount: '15.00', paidAt: oct(7), categoryId: customId },
      { amount: '5.00', paidAt: oct(7), categoryId: 'food' },
      { amount: '30.00', paidAt: oct(7), categoryId: personalId },
    ]);
    expect((await board(u, g.id, `?month=${MONTH}&tab=food`)).entries[0].total).toBe('20.00');
    expect((await board(u, g.id)).entries[0].total).toBe('50.00');
  });

  it('TC-LB-06/07: 23:59 MYT on the last day counts in that month; a member who joined on the 20th counts the whole month', async () => {
    const owner = await socialUser(app, 'lbo');
    const late = await socialUser(app, 'lbl');
    await syncPayments(app, late, [
      { amount: '11.00', paidAt: '2026-10-02T04:00:00.000Z' },
      // 23:59 MYT on 31 Oct = 15:59 UTC.
      { amount: '22.00', paidAt: '2026-10-31T15:59:00.000Z' },
      // 00:00 MYT on 1 Nov belongs to November.
      { amount: '99.00', paidAt: '2026-10-31T16:00:00.000Z' },
    ]);
    travel(app, new Date('2026-10-20T04:00:00.000Z'));
    const g = await groupWith(app, owner, [late], 'Late');
    travel(app, null);
    const lb = await board(owner, g.id);
    const entry = lb.entries.find((e) => e.user.id === late.id);
    expect(entry).toMatchObject({ total: '33.00', ranked: true });
    const nov = await board(owner, g.id, '?month=2026-11');
    expect(nov.entries.find((e) => e.user.id === late.id)?.total).toBe('99.00');
  });

  it('TC-LB-08 / TC-SEC-01: a non-member gets 404; a member who left is not shown', async () => {
    const owner = await socialUser(app, 'lbn');
    const leaver = await socialUser(app, 'lbx');
    const stranger = await socialUser(app, 'lbs');
    const g = await groupWith(app, owner, [leaver], 'Members');
    await syncPayments(app, leaver, [{ amount: '1.00', paidAt: oct(1) }]);
    expect((await board(owner, g.id)).entries).toHaveLength(2);
    const res = await api(app, stranger.username).get(`/v1/groups/${g.id}/leaderboard`).expect(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
    await api(app, stranger.username).get(`/v1/groups/${uuidv7()}/leaderboard`).expect(404);
    await api(app, stranger.username).get(`/v1/groups/${g.id}`).expect(404);
    await api(app, leaver.username).delete(`/v1/groups/${g.id}/members/${leaver.id}`).expect(204);
    expect((await board(owner, g.id)).entries.map((e) => e.user.id)).toEqual([owner.id]);
    await api(app, leaver.username).get(`/v1/groups/${g.id}/leaderboard`).expect(404);
  });

  it('TC-PERF-04: leaderboard for 10 members × a full month, p95 < 200 ms', async () => {
    const members: SocialUser[] = [];
    for (let i = 0; i < 10; i++) members.push(await socialUser(app, 'lbp'));
    const g = await groupWith(app, members[0], members.slice(1), 'Perf');
    // ~120 payments per member over the month, spread across categories.
    const cats = ['food', 'groceries', 'transport', 'bills', 'shopping', 'savings', null];
    await ds.query(
      `INSERT INTO payments (id, user_id, amount, type, counterparty_name, counterparty_key,
          counterparty_class, category_id, paid_at, source, dedup_key, capture_format,
          client_updated_at, device_id)
       SELECT gen_random_uuid(), m.id, (1 + (g % 50))::numeric(14,2), 'spent', 'Shop', 'shop',
              'business', ($2::text[])[1 + (g % 7)],
              timestamptz '2026-09-30 16:00:00+00' + ((g * 6) || ' hours')::interval,
              'manual', md5(m.id::text || g), 'known', now(), 'perf'
         FROM unnest($1::uuid[]) AS m(id), generate_series(1, 120) g`,
      [members.map((m) => m.id), cats],
    );
    const times: number[] = [];
    for (let i = 0; i < 20; i++) {
      const t = Date.now();
      const tab = i % 2 === 0 ? 'total' : 'food';
      await api(app, members[i % 10].username)
        .get(`/v1/groups/${g.id}/leaderboard?month=${MONTH}&tab=${tab}`)
        .expect(200);
      times.push(Date.now() - t);
    }
    times.sort((a, b) => a - b);
    expect(times[Math.floor(times.length * 0.95) - 1]).toBeLessThan(200);
    const lb = await board(members[0], g.id);
    expect(lb.entries.filter((e) => e.ranked)).toHaveLength(10);
  });
});
