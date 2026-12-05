import { Inject, Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error';
import { decodeCursor, DEFAULT_PAGE_LIMIT, Page, toPage } from '../../common/pagination/cursor';
import { Clock } from '../../common/time/clock';
import {
  isValidMonth,
  mytMonthOf,
  mytMonthRange,
  previousMonth,
} from '../../common/time/time.rules';
import { INSIGHT_WRITER, InsightDraft, InsightWriter, InsightWriterInput } from '../ai/ai.types';
import type { SummarySource } from './entities/insight.entity';
import { buildFacts, DEFAULT_TARGETS, Fact, factsWindowStart, GroupRank } from './facts.rules';
import { monthLabel } from './format.rules';
import { GROUP_RANKS, GroupRanksSource, INSIGHT_NOTIFIER, InsightNotifier } from './insights.ports';
import { InsightsRepository } from './insights.repository';
import { factsChanged, insightCustomId, templateSummary, toAiFacts } from './summary.rules';
import { SUMMARY_MIN_FACTS, validateSummary } from './validate.rules';

export interface GenerateOptions {
  /** Only these users (dev endpoint); default every user with a counted payment. */
  userIds?: string[];
  /** Replace an existing insight (dev endpoint). The job never does (BR-INS-06). */
  overwrite?: boolean;
  /**
   * On demand: direct requests instead of a batch, no "summary ready" push, errors thrown
   * instead of counted, and AI_UNAVAILABLE instead of a template when the AI fails.
   */
  direct?: boolean;
}

/** Calls of POST /v1/insights/{month}/generate per user per hour (each is one AI call). */
export const GENERATE_LIMIT = { limit: 15, ttl: 60 * 60_000 };

export interface GenerateReport {
  month: string;
  /** Users with at least one counted payment in the month. */
  users: number;
  /** Already had an insight for the month (job re-run, TC-INS-06). */
  skipped: number;
  written: number;
  ai: number;
  template: number;
  failed: number;
}

export interface UserFacts {
  facts: Fact[];
  personNames: string[];
}

export interface InsightListItem {
  month: string;
  monthLabel: string;
  summarySource: SummarySource;
  writtenAt: string;
}

export interface InsightView extends InsightListItem {
  summary: string;
  changedSinceWritten: boolean;
  facts: { id: string; priority: number; text: string; display: string[] }[];
}

interface Prepared extends UserFacts {
  userId: string;
  input: InsightWriterInput;
}

/**
 * Monthly insights (spec 9, 14.2–14.3, 13.10). Facts are rules; the AI only writes the
 * summary, which is checked in code (TR-AI-12) and replaced by a template when it fails twice.
 */
@Injectable()
export class InsightsService {
  private readonly logger = new Logger(InsightsService.name);

  constructor(
    private readonly repo: InsightsRepository,
    @Inject(INSIGHT_WRITER) private readonly writer: InsightWriter,
    @Inject(INSIGHT_NOTIFIER) private readonly notifier: InsightNotifier,
    @Inject(GROUP_RANKS) private readonly ranks: GroupRanksSource,
    private readonly clock: Clock,
  ) {}

  /** Facts of one user and month, recalculated from the current data (BR-INS-06). */
  async factsFor(userId: string, month: string): Promise<UserFacts> {
    const window = mytMonthRange(factsWindowStart(month));
    const { start, end } = mytMonthRange(month);
    const [payments, categories, targets, ranks, persons, profile] = await Promise.all([
      this.repo.countedPayments(userId, window.start, end),
      this.repo.categories(userId),
      this.repo.planTargets(userId),
      this.groupRanks(userId, month),
      this.repo.personNames(userId, start, end),
      this.repo.profile(userId),
    ]);
    const facts = buildFacts({
      month,
      payments,
      categories,
      targets: targets ?? DEFAULT_TARGETS,
      ranks,
    });
    const personNames = [
      ...persons,
      profile?.displayName,
      profile?.username,
      profile?.email,
    ].filter((n): n is string => typeof n === 'string' && n.trim().length > 0);
    return { facts, personNames };
  }

  /** The job for the previous MYT month (BR-INS-01: 1st of the month, 00:30 MYT). */
  runMonthlyJob(): Promise<GenerateReport> {
    return this.generateForMonth(previousMonth(mytMonthOf(this.clock.now())));
  }

  /**
   * The caller's insight for a past or the current MYT month, written again now with direct
   * AI requests. A month without counted payments writes nothing (users: 0, no AI call).
   */
  async generateMine(userId: string, month: string): Promise<GenerateReport> {
    if (!isValidMonth(month)) throw AppError.validation('month must be YYYY-MM.', { month });
    if (month > mytMonthOf(this.clock.now())) {
      throw AppError.validation('month must not be in the future.', { month });
    }
    return this.generateForMonth(month, { userIds: [userId], overwrite: true, direct: true });
  }

  /**
   * Builds and stores the month's insight for every user with a counted payment: facts →
   * one Message Batch → validate → one direct retry → template → store → notify.
   */
  async generateForMonth(month: string, options: GenerateOptions = {}): Promise<GenerateReport> {
    if (!isValidMonth(month)) throw AppError.validation('month must be YYYY-MM.', { month });
    const { start, end } = mytMonthRange(month);
    const all = await this.repo.usersWithCountedPayments(start, end, options.userIds);
    const existing = options.overwrite
      ? new Set<string>()
      : await this.repo.existingUserIds(month, all);
    const todo = all.filter((id) => !existing.has(id));
    const report: GenerateReport = {
      month,
      users: all.length,
      skipped: all.length - todo.length,
      written: 0,
      ai: 0,
      template: 0,
      failed: 0,
    };
    const label = monthLabel(month);

    const prepared: Prepared[] = [];
    for (const userId of todo) {
      try {
        const f = await this.factsFor(userId, month);
        prepared.push({ userId, ...f, input: { month: label, facts: toAiFacts(f.facts) } });
      } catch (err) {
        if (options.direct) throw err;
        report.failed += 1;
        this.logFailure(userId, month, err);
      }
    }

    // TR-AI-10: every user's request in one batch, read back by custom_id (direct: one by one).
    const forAi = prepared.filter((p) => p.facts.length >= SUMMARY_MIN_FACTS);
    let batch = new Map<string, InsightDraft | null>();
    if (options.direct) {
      for (const p of forAi) {
        batch.set(insightCustomId(p.userId, month), await this.writer.write(p.input));
      }
    } else if (forAi.length) {
      batch = await this.writer.writeBatch(
        forAi.map((p) => ({ customId: insightCustomId(p.userId, month), input: p.input })),
      );
    }

    const notify: string[] = [];
    for (const p of prepared) {
      try {
        const draft =
          p.facts.length >= SUMMARY_MIN_FACTS
            ? await this.acceptedDraft(p, batch.get(insightCustomId(p.userId, month)) ?? null)
            : null;
        if (!draft && options.direct && p.facts.length >= SUMMARY_MIN_FACTS) {
          throw new AppError('AI_UNAVAILABLE', 'The AI could not write the summary.');
        }
        const source: SummarySource = draft ? 'ai' : 'template';
        const written = await this.repo.save(
          {
            userId: p.userId,
            month,
            facts: p.facts,
            summary: draft ? draft.summary : templateSummary(p.facts),
            summarySource: source,
            model: draft ? draft.model : null,
          },
          options.overwrite ?? false,
        );
        if (!written) {
          report.skipped += 1;
          continue;
        }
        report.written += 1;
        report[source] += 1;
        notify.push(p.userId);
      } catch (err) {
        if (options.direct) throw err;
        report.failed += 1;
        this.logFailure(p.userId, month, err);
      }
    }

    if (notify.length > 0 && !options.direct) {
      try {
        await this.notifier.notify('insight_ready', notify, { month });
      } catch (err) {
        this.logger.warn({ msg: 'insight_notify_failed', month, err: String(err) });
      }
    }
    this.logger.log({ msg: 'insights_generated', ...report });
    return report;
  }

  /**
   * BR-INS-04 / TR-AI-11: the batch answer if it passes; otherwise one direct retry (with the
   * problems list when the answer was invalid); null → template.
   */
  private async acceptedDraft(
    p: Prepared,
    first: InsightDraft | null,
  ): Promise<InsightDraft | null> {
    const check = (d: InsightDraft) =>
      validateSummary(d.summary, d.factIdsUsed, p.facts, p.personNames);
    const problems = first ? check(first) : [];
    if (first && problems.length === 0) return first;
    const retry = await this.writer.write(p.input, problems);
    return retry && check(retry).length === 0 ? retry : null;
  }

  async list(
    userId: string,
    cursor?: string,
    limit = DEFAULT_PAGE_LIMIT,
  ): Promise<Page<InsightListItem>> {
    let before: string | undefined;
    if (cursor) {
      const c = decodeCursor<{ m?: unknown }>(cursor);
      if (typeof c.m !== 'string' || !isValidMonth(c.m)) {
        throw AppError.validation('The cursor is not valid.', { field: 'cursor' });
      }
      before = c.m;
    }
    const rows = await this.repo.list(userId, limit + 1, before);
    const page = toPage(rows, limit, (last) => ({ m: last.month }));
    return {
      items: page.items.map((r) => ({
        month: r.month,
        monthLabel: monthLabel(r.month),
        summarySource: r.summarySource,
        writtenAt: r.createdAt.toISOString(),
      })),
      nextCursor: page.nextCursor,
    };
  }

  /** Stored summary + live facts (BR-INS-05/06). 404 when no insight was made. */
  async getMonth(userId: string, month: string): Promise<InsightView> {
    if (!isValidMonth(month)) throw AppError.validation('month must be YYYY-MM.', { month });
    const row = await this.repo.find(userId, month);
    if (!row) throw AppError.notFound('Insight');
    const window = mytMonthRange(factsWindowStart(month));
    const [{ facts }, edited] = await Promise.all([
      this.factsFor(userId, month),
      this.repo.changedSince(userId, window.start, mytMonthRange(month).end, row.createdAt),
    ]);
    const stored = Array.isArray(row.facts) ? (row.facts as Fact[]) : [];
    return {
      month: row.month,
      monthLabel: monthLabel(row.month),
      summary: row.summary,
      summarySource: row.summarySource,
      writtenAt: row.createdAt.toISOString(),
      // Only the user's own edits count: a change of the fact rules (or of other members'
      // group ranks) since the summary was written is not "later changes".
      changedSinceWritten: edited && factsChanged(stored, facts),
      facts: toAiFacts(facts),
    };
  }

  private async groupRanks(userId: string, month: string): Promise<GroupRank[]> {
    try {
      return await this.ranks.ranksForUser(userId, month);
    } catch (err) {
      this.logger.warn({ msg: 'insight_ranks_failed', month, err: String(err) });
      return [];
    }
  }

  private logFailure(userId: string, month: string, err: unknown): void {
    this.logger.error({
      msg: 'insight_failed',
      userId,
      month,
      err: err instanceof Error ? err.message : String(err),
    });
  }
}
