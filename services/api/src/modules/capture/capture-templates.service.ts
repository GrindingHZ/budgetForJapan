import { Injectable } from '@nestjs/common';
import { EntityManager } from 'typeorm';
import { Clock } from '../../common/time/clock';
import { AppConfig } from '../../config/app-config';
import { computeVoterHash } from '../suggestions/crowd.rules';
import {
  answerFromTemplate,
  candidateFrom,
  isPromoChannel,
  shouldReject,
  shouldTrust,
  TEMPLATE_CACHE_MS,
  type ActiveTemplate,
  type Extraction,
  type ExtractionResult,
} from './capture.rules';
import { CaptureTemplatesRepository, type PublishedTemplate } from './capture-templates.repository';
import { matchTemplate } from './skeleton';

export interface TemplateInput {
  app: string;
  title: string | null;
  text: string;
  channel: string | null;
}

/**
 * Learned notification templates (ADR 0025): answering from them, learning candidates from
 * AI readings, promotion on distinct voters, rejection on votes. Voters are the crowd HMAC of
 * the user id (BR-CRD-03).
 */
@Injectable()
export class CaptureTemplatesService {
  private readonly cache = new Map<string, { at: number; templates: ActiveTemplate[] }>();

  constructor(
    private readonly repo: CaptureTemplatesRepository,
    private readonly config: AppConfig,
    private readonly clock: Clock,
  ) {}

  voterHash(userId: string): string {
    return computeVoterHash(this.config.crowdHashSecret, userId);
  }

  private async active(app: string): Promise<ActiveTemplate[]> {
    const now = this.clock.now().getTime();
    const hit = this.cache.get(app);
    if (hit && now - hit.at < TEMPLATE_CACHE_MS) return hit.templates;
    const templates = await this.repo.listActive(app);
    this.cache.set(app, { at: now, templates });
    return templates;
  }

  private invalidate(apps: string[]): void {
    for (const app of apps) this.cache.delete(app);
  }

  /** The first of the app's candidate or trusted templates that reads the notification. */
  async answer(id: string, item: TemplateInput): Promise<ExtractionResult | null> {
    for (const t of await this.active(item.app)) {
      const m = matchTemplate(t, item.title, item.text);
      if (m) return answerFromTemplate(id, t, m);
    }
    return null;
  }

  /** Adds the voter to each template's seen set; promotes candidates seen by enough voters. */
  async markSeen(templateIds: string[], voterHash: string): Promise<number> {
    const ids = [...new Set(templateIds)];
    const counts = await this.repo.markSeen(ids, voterHash);
    const due = counts.filter((c) => shouldTrust('candidate', c.seen)).map((c) => c.id);
    const apps = await this.repo.promote(due);
    this.invalidate(apps);
    return apps.length;
  }

  /**
   * Stores the candidate an AI reading teaches (if any) and returns the template id that now
   * stands for this wording: null when nothing was stored or the wording was rejected. A new
   * row counts toward the item's channel.
   */
  async learn(item: TemplateInput, reading: Extraction): Promise<string | null> {
    const draft = candidateFrom(item, reading);
    if (!draft) return null;
    const outcome = await this.repo.insertCandidate(draft);
    if (outcome === 'inserted') {
      this.invalidate([item.app]);
      if (item.channel) await this.repo.bumpChannel(item.app, item.channel, draft.isPayment);
      return draft.id;
    }
    return outcome === 'candidate' || outcome === 'trusted' ? draft.id : null;
  }

  /** GET /v1/capture/templates: trusted and rejected changes, and promotion channels. */
  async published(since: Date | null): Promise<{
    templates: PublishedTemplate[];
    promoChannels: { app: string; channel: string }[];
  }> {
    const templates = await this.repo.listPublished(since);
    const promoChannels = (await this.repo.listPaymentFreeChannels())
      .filter(isPromoChannel)
      .map(({ app, channel }) => ({ app, channel }));
    return { templates, promoChannels };
  }

  /** The latest vote of the voter counts; templates outvoted become rejected. */
  async feedback(
    items: { templateId: string; isPayment: boolean }[],
    voterHash: string,
  ): Promise<{ voted: number; rejected: number }> {
    const latest = new Map(items.map((i) => [i.templateId, i.isPayment]));
    const tallies = await this.repo.vote(
      [...latest].map(([templateId, isPayment]) => ({ templateId, isPayment })),
      voterHash,
    );
    const due = tallies.filter((t) => t.status !== 'rejected' && shouldReject(t)).map((t) => t.id);
    const apps = await this.repo.reject(due);
    this.invalidate(apps);
    return { voted: tallies.length, rejected: apps.length };
  }

  /** Account deletion (BR-ACC-08): the user's seen marks and votes. */
  removeVoter(userId: string, manager: EntityManager): Promise<number> {
    return this.repo.removeVoter(this.voterHash(userId), manager);
  }

  /** Reserves AI reads for the voter today (UTC) within both daily quotas. */
  reserveAiReads(voterHash: string, day: string, wanted: number): Promise<number> {
    return this.repo.reserveAiReads(voterHash, day, wanted, {
      user: this.config.ai.extractUserDaily,
      global: this.config.ai.extractGlobalDaily,
    });
  }
}
