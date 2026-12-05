import { AppError } from '../../../common/errors/app-error';
import { encodeCursor } from '../../../common/pagination/cursor';
import type { InsightDraft, InsightWriter } from '../../ai/ai.types';
import {
  buildInsightBatchParams,
  buildInsightDirectParams,
} from '../../ai/anthropic-insight-writer';
import { DEFAULT_CATEGORIES } from '../../categories/categories.rules';
import type { FactPayment } from '../facts.rules';
import type { GroupRanksSource, InsightNotifier } from '../insights.ports';
import { InsightsRepository } from '../insights.repository';
import { InsightsService } from '../insights.service';
import { insightCustomId } from '../summary.rules';

const U1 = '0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b';
const U2 = '0190a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5c';
const MONTH = '2026-11';
const NOV = (d: number) => new Date(Date.UTC(2026, 10, d, 4));

function payment(o: Partial<FactPayment> & { amount: string }): FactPayment {
  return {
    type: 'spent',
    categoryId: 'food',
    counterpartyKey: 'grabfood',
    counterpartyName: 'GrabFood',
    counterpartyClass: 'business',
    paidAt: NOV(10),
    ...o,
  };
}

/** Rich enough for several facts; includes a person payment and (wrongly) raw text. */
const PAYMENTS = [
  payment({
    amount: '5000.00',
    type: 'received',
    categoryId: 'income',
    counterpartyKey: 'acme',
    counterpartyName: 'Acme',
  }),
  payment({ amount: '320.00' }),
  payment({
    amount: '210.50',
    categoryId: 'groceries',
    counterpartyKey: 'jaya grocer',
    counterpartyName: 'Jaya Grocer',
  }),
  {
    ...payment({
      amount: '900.00',
      categoryId: 'other',
      counterpartyKey: 'ali bin abu',
      counterpartyName: 'ALI BIN ABU',
      counterpartyClass: 'person',
    }),
    // Never selected by the repository; here to prove facts never copy it (BR-PRV-03).
    rawNotificationText: 'You have transferred RM 900.00 to ALI BIN ABU ref 8812',
  } as FactPayment,
];

const CATEGORIES = DEFAULT_CATEGORIES.map((c) => ({
  id: c.id,
  name: c.name,
  type: c.type,
  bucket: c.bucket,
  countsAsIncome: c.countsAsIncome,
}));

function setup() {
  const repo = {
    usersWithCountedPayments: jest.fn().mockResolvedValue([U1]),
    existingUserIds: jest.fn().mockResolvedValue(new Set()),
    countedPayments: jest.fn().mockResolvedValue(PAYMENTS),
    categories: jest.fn().mockResolvedValue(CATEGORIES),
    planTargets: jest.fn().mockResolvedValue(null),
    personNames: jest.fn().mockResolvedValue(['ALI BIN ABU']),
    profile: jest.fn().mockResolvedValue({
      displayName: 'Mei Ling',
      username: 'meiling',
      email: 'mei@example.com',
    }),
    save: jest.fn().mockResolvedValue(true),
    changedSince: jest.fn().mockResolvedValue(true),
    find: jest.fn(),
    list: jest.fn(),
  } as unknown as jest.Mocked<InsightsRepository>;
  const writer = { write: jest.fn(), writeBatch: jest.fn() } as jest.Mocked<InsightWriter>;
  const notifier = { notify: jest.fn().mockResolvedValue({}) } as jest.Mocked<InsightNotifier>;
  const ranks = { ranksForUser: jest.fn().mockResolvedValue([]) } as jest.Mocked<GroupRanksSource>;
  const clock = { now: () => new Date('2026-11-30T16:30:00.000Z') }; // 1 Dec 00:30 MYT
  const svc = new InsightsService(repo, writer, notifier, ranks, clock);
  return { repo, writer, notifier, ranks, svc };
}

/** A summary that passes validateSummary for PAYMENTS. */
const GOOD: InsightDraft = {
  summary:
    'Wants reached RM 1,220.00 against the RM 1,500.00 target. Most of it was GrabFood at RM 320.00.',
  factIdsUsed: ['F01', 'F04'],
  model: 'claude-opus-5-5',
};
const BAD: InsightDraft = { ...GOOD, summary: 'Great month! You spent RM 123.45.' };

describe('InsightsService.generateForMonth (BR-INS-01..04, TR-AI-10/11)', () => {
  it('stores a valid batch answer as ai and pushes "summary ready" once', async () => {
    const { svc, repo, writer, notifier } = setup();
    writer.writeBatch.mockImplementation(
      async (reqs) => new Map(reqs.map((r) => [r.customId, GOOD])),
    );
    const report = await svc.generateForMonth(MONTH);
    expect(report).toEqual({
      month: MONTH,
      users: 1,
      skipped: 0,
      written: 1,
      ai: 1,
      template: 0,
      failed: 0,
    });
    expect(writer.writeBatch).toHaveBeenCalledWith([
      expect.objectContaining({ customId: insightCustomId(U1, MONTH) }),
    ]);
    expect(writer.write).not.toHaveBeenCalled();
    expect(repo.save).toHaveBeenCalledWith(
      expect.objectContaining({
        userId: U1,
        month: MONTH,
        summary: GOOD.summary,
        summarySource: 'ai',
        model: 'claude-opus-5-5',
      }),
      false,
    );
    expect(notifier.notify).toHaveBeenCalledWith('insight_ready', [U1], { month: MONTH });
  });

  it('TC-INS-05: refusal (no batch answer), then a failing retry → template stored', async () => {
    const { svc, repo, writer } = setup();
    writer.writeBatch.mockResolvedValue(new Map([[insightCustomId(U1, MONTH), null]]));
    writer.write.mockResolvedValue(BAD);
    const report = await svc.generateForMonth(MONTH);
    expect(report).toMatchObject({ written: 1, ai: 0, template: 1 });
    // A failed result is retried without a problems list.
    expect(writer.write).toHaveBeenCalledWith(
      expect.objectContaining({ month: 'November 2026' }),
      [],
    );
    const saved = repo.save.mock.calls[0][0];
    expect(saved.summarySource).toBe('template');
    expect(saved.model).toBeNull();
    expect(saved.summary).toMatch(/^Needs: RM 210\.50 of the RM 2,500\.00 target/);
  });

  it('an invalid batch answer is retried once with the problems; a valid retry is stored', async () => {
    const { svc, repo, writer } = setup();
    writer.writeBatch.mockImplementation(
      async (reqs) => new Map(reqs.map((r) => [r.customId, BAD])),
    );
    writer.write.mockResolvedValue({ ...GOOD, model: 'claude-opus-4-8' });
    await svc.generateForMonth(MONTH);
    const problems = writer.write.mock.calls[0][1]!;
    expect(problems).toEqual(
      expect.arrayContaining(['unknown number "RM 123.45"', 'no exclamation marks']),
    );
    expect(writer.write).toHaveBeenCalledTimes(1);
    expect(repo.save.mock.calls[0][0]).toMatchObject({
      summarySource: 'ai',
      model: 'claude-opus-4-8',
    });
  });

  it('a retry that names a person fails the privacy check (template)', async () => {
    const { svc, repo, writer } = setup();
    writer.writeBatch.mockResolvedValue(new Map());
    writer.write.mockResolvedValue({
      ...GOOD,
      summary: `${GOOD.summary.slice(0, -1)} and ALI BIN ABU.`,
    });
    await svc.generateForMonth(MONTH);
    expect(repo.save.mock.calls[0][0].summarySource).toBe('template');
  });

  it('TC-INS-06 (unit): users that already have the month are skipped, no AI call', async () => {
    const { svc, repo, writer, notifier } = setup();
    repo.usersWithCountedPayments.mockResolvedValue([U1, U2]);
    repo.existingUserIds.mockResolvedValue(new Set([U1, U2]));
    const report = await svc.generateForMonth(MONTH);
    expect(report).toMatchObject({ users: 2, skipped: 2, written: 0 });
    expect(writer.writeBatch).not.toHaveBeenCalled();
    expect(notifier.notify).not.toHaveBeenCalled();
    // A row written meanwhile by another run is not overwritten.
    repo.existingUserIds.mockResolvedValue(new Set());
    repo.usersWithCountedPayments.mockResolvedValue([U1]);
    repo.save.mockResolvedValue(false);
    writer.writeBatch.mockResolvedValue(new Map());
    writer.write.mockResolvedValue(null);
    expect(await svc.generateForMonth(MONTH)).toMatchObject({ skipped: 1, written: 0 });
  });

  it('overwrite (dev) regenerates for the given users', async () => {
    const { svc, repo, writer } = setup();
    writer.writeBatch.mockResolvedValue(new Map());
    writer.write.mockResolvedValue(GOOD);
    await svc.generateForMonth(MONTH, { userIds: [U1], overwrite: true });
    expect(repo.usersWithCountedPayments).toHaveBeenCalledWith(expect.any(Date), expect.any(Date), [
      U1,
    ]);
    expect(repo.existingUserIds).not.toHaveBeenCalled();
    expect(repo.save).toHaveBeenCalledWith(expect.anything(), true);
  });

  it('fewer than 2 facts skip the AI and use the template', async () => {
    const { svc, repo, writer } = setup();
    repo.countedPayments.mockResolvedValue([
      payment({ amount: '10.00', type: 'received', categoryId: null, counterpartyClass: 'person' }),
    ]);
    await svc.generateForMonth(MONTH);
    expect(writer.writeBatch).not.toHaveBeenCalled();
    expect(repo.save.mock.calls[0][0]).toMatchObject({
      summarySource: 'template',
      summary: '1 payment has no category yet, totalling RM 10.00.',
    });
  });

  it('one user failing does not stop the others; push and rank failures are swallowed', async () => {
    const { svc, repo, writer, notifier, ranks } = setup();
    repo.usersWithCountedPayments.mockResolvedValue([U1, U2]);
    repo.categories.mockRejectedValueOnce(new Error('db down'));
    ranks.ranksForUser.mockRejectedValue(new Error('no leaderboard'));
    writer.writeBatch.mockImplementation(
      async (reqs) => new Map(reqs.map((r) => [r.customId, GOOD])),
    );
    repo.save.mockRejectedValueOnce(new Error('write failed'));
    notifier.notify.mockRejectedValue(new Error('db down'));
    const report = await svc.generateForMonth(MONTH);
    expect(report).toMatchObject({ users: 2, failed: 2, written: 0 });
    expect(await svc.generateForMonth(MONTH)).toMatchObject({ written: 2, failed: 0 });
  });

  it('F10 comes from the group ranks port', async () => {
    const { svc, ranks } = setup();
    ranks.ranksForUser.mockResolvedValue([
      { groupId: 'g', groupName: 'Family', rank: 1, memberCount: 3 },
    ]);
    const { facts } = await svc.factsFor(U1, MONTH);
    expect(facts.find((f) => f.id === 'F10')?.text).toBe(
      'Group leaderboard (Total): rank 1 of 3 in Family',
    );
    expect(ranks.ranksForUser).toHaveBeenCalledWith(U1, MONTH);
  });

  it('runMonthlyJob summarises the previous MYT month', async () => {
    const { svc, repo } = setup();
    repo.usersWithCountedPayments.mockResolvedValue([]);
    await expect(svc.runMonthlyJob()).resolves.toMatchObject({ month: '2026-11', users: 0 });
    expect(repo.usersWithCountedPayments).toHaveBeenCalledWith(
      new Date('2026-10-31T16:00:00.000Z'),
      new Date('2026-11-30T16:00:00.000Z'),
      undefined,
    );
  });

  it('rejects a bad month', async () => {
    const { svc } = setup();
    await expect(svc.generateForMonth('2026-13')).rejects.toBeInstanceOf(AppError);
    await expect(svc.getMonth(U1, 'nope')).rejects.toBeInstanceOf(AppError);
  });
});

describe('InsightsService.generateMine (on demand, direct requests)', () => {
  const code = (p: Promise<unknown>) =>
    p.then(
      () => 'resolved',
      (e: AppError) => e.code,
    );

  it("writes the caller's month with a direct request, replaces it, no batch, no push", async () => {
    const { svc, repo, writer, notifier } = setup();
    writer.write.mockResolvedValue(GOOD);
    const report = await svc.generateMine(U1, MONTH);
    expect(report).toMatchObject({ month: MONTH, users: 1, written: 1, ai: 1, failed: 0 });
    expect(repo.usersWithCountedPayments).toHaveBeenCalledWith(expect.any(Date), expect.any(Date), [
      U1,
    ]);
    expect(writer.writeBatch).not.toHaveBeenCalled();
    expect(writer.write).toHaveBeenCalledTimes(1);
    expect(repo.save).toHaveBeenCalledWith(expect.objectContaining({ summarySource: 'ai' }), true);
    expect(notifier.notify).not.toHaveBeenCalled();
  });

  it('an invalid first answer is retried once with the problems', async () => {
    const { svc, writer } = setup();
    writer.write.mockResolvedValueOnce(BAD).mockResolvedValueOnce(GOOD);
    await expect(svc.generateMine(U1, MONTH)).resolves.toMatchObject({ ai: 1 });
    expect(writer.write).toHaveBeenCalledTimes(2);
    expect(writer.write.mock.calls[1][1]).toContain('no exclamation marks');
  });

  it('no valid answer is AI_UNAVAILABLE and the stored insight is kept', async () => {
    const { svc, repo, writer } = setup();
    writer.write.mockResolvedValue(null);
    await expect(code(svc.generateMine(U1, MONTH))).resolves.toBe('AI_UNAVAILABLE');
    expect(writer.write).toHaveBeenCalledTimes(2);
    expect(repo.save).not.toHaveBeenCalled();
  });

  it('fewer than 2 facts still store the template without an AI call', async () => {
    const { svc, repo, writer } = setup();
    repo.countedPayments.mockResolvedValue([
      payment({ amount: '10.00', type: 'received', categoryId: null, counterpartyClass: 'person' }),
    ]);
    await expect(svc.generateMine(U1, MONTH)).resolves.toMatchObject({ template: 1 });
    expect(writer.write).not.toHaveBeenCalled();
  });

  it('a month without payments writes nothing; errors are thrown, not counted', async () => {
    const { svc, repo, writer } = setup();
    repo.usersWithCountedPayments.mockResolvedValueOnce([]);
    await expect(svc.generateMine(U1, '2026-03')).resolves.toMatchObject({ users: 0, written: 0 });
    expect(writer.write).not.toHaveBeenCalled();
    repo.categories.mockRejectedValueOnce(new Error('db down'));
    await expect(svc.generateMine(U1, MONTH)).rejects.toThrow('db down');
  });

  it('accepts the current MYT month; rejects a future or bad month', async () => {
    const { svc, repo, writer } = setup();
    writer.write.mockResolvedValue(GOOD);
    repo.usersWithCountedPayments.mockResolvedValue([]);
    // The clock is 1 Dec 2026 00:30 MYT.
    await expect(svc.generateMine(U1, '2026-12')).resolves.toMatchObject({ month: '2026-12' });
    await expect(code(svc.generateMine(U1, '2027-01'))).resolves.toBe('VALIDATION_FAILED');
    await expect(code(svc.generateMine(U1, '2026-13'))).resolves.toBe('VALIDATION_FAILED');
  });
});

describe('TC-INS-08: AI request bodies hold only facts', () => {
  it('no raw text, person names, user id, user name or email (snapshot)', async () => {
    const { svc, writer } = setup();
    writer.writeBatch.mockResolvedValue(new Map());
    writer.write.mockResolvedValue(null);
    await svc.generateForMonth(MONTH);
    const [request] = writer.writeBatch.mock.calls[0][0];
    const batchBody = JSON.stringify(buildInsightBatchParams('claude-opus-5-5', request.input));
    const retryBody = JSON.stringify(
      buildInsightDirectParams('claude-opus-5-5', request.input, ['unknown number "RM 1.00"']),
    );
    for (const body of [batchBody, retryBody]) {
      for (const secret of [
        U1,
        'ALI',
        'Ali',
        'transferred',
        'ref 8812',
        'Mei Ling',
        'meiling',
        'mei@example.com',
      ]) {
        expect(body).not.toContain(secret);
      }
    }
    expect(JSON.parse(batchBody)).toMatchSnapshot();
  });
});

describe('InsightsService list / getMonth (BR-INS-05/06)', () => {
  const row = (month: string, facts: unknown = []) => ({
    userId: U1,
    month,
    facts,
    summary: 'S.',
    summarySource: 'ai' as const,
    model: 'm',
    createdAt: new Date('2026-12-01T00:00:00.000Z'),
    updatedAt: new Date('2026-12-01T00:00:00.000Z'),
  });

  it('lists newest first with a month cursor', async () => {
    const { svc, repo } = setup();
    repo.list.mockResolvedValue([row('2026-11'), row('2026-10'), row('2026-09')]);
    const page = await svc.list(U1, undefined, 2);
    expect(page.items.map((i) => i.monthLabel)).toEqual(['November 2026', 'October 2026']);
    expect(page.items[0]).toEqual({
      month: '2026-11',
      monthLabel: 'November 2026',
      summarySource: 'ai',
      writtenAt: '2026-12-01T00:00:00.000Z',
    });
    expect(page.nextCursor).not.toBeNull();
    repo.list.mockResolvedValue([]);
    await svc.list(U1, page.nextCursor!, 2);
    expect(repo.list).toHaveBeenLastCalledWith(U1, 3, '2026-10');
    await expect(svc.list(U1, encodeCursor({ m: 'x' }))).rejects.toBeInstanceOf(AppError);
  });

  it('404 without an insight; live facts and the changed flag', async () => {
    const { svc, repo } = setup();
    repo.find.mockResolvedValue(null);
    await expect(svc.getMonth(U1, MONTH)).rejects.toMatchObject({ code: 'NOT_FOUND' });

    const { facts } = await svc.factsFor(U1, MONTH);
    repo.find.mockResolvedValue(row(MONTH, facts));
    const same = await svc.getMonth(U1, MONTH);
    expect(same.changedSinceWritten).toBe(false);
    expect(same.facts[0]).toEqual({
      id: 'F01',
      priority: 1,
      text: expect.any(String),
      display: expect.any(Array),
    });

    repo.find.mockResolvedValue(row(MONTH, facts.slice(1)));
    expect((await svc.getMonth(U1, MONTH)).changedSinceWritten).toBe(true);
    repo.find.mockResolvedValue(row(MONTH, 'corrupt'));
    expect((await svc.getMonth(U1, MONTH)).changedSinceWritten).toBe(true);
  });

  it('BR-INS-06 changed fact rules without edits since then are not "later changes"', async () => {
    const { svc, repo } = setup();
    const { facts } = await svc.factsFor(U1, MONTH);
    repo.find.mockResolvedValue(row(MONTH, facts.slice(1)));
    repo.changedSince.mockResolvedValue(false);
    expect((await svc.getMonth(U1, MONTH)).changedSinceWritten).toBe(false);
    expect(repo.changedSince).toHaveBeenCalledWith(
      U1,
      new Date('2026-07-31T16:00:00.000Z'),
      new Date('2026-11-30T16:00:00.000Z'),
      new Date('2026-12-01T00:00:00.000Z'),
    );
  });
});
