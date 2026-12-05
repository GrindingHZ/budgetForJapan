import { Inject, Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error';
import { Clock } from '../../common/time/clock';
import { AppConfig } from '../../config/app-config';
import { CAPTURE_EXTRACTOR, type CaptureExtractor } from '../ai/ai.types';
import { dedupeById, ExtractionResult, utcDay, validateExtractions } from './capture.rules';
import { CaptureTemplatesService } from './capture-templates.service';

export interface ExtractItem {
  id: string;
  app: string;
  title?: string | null;
  text: string;
  postedAt?: string;
  channel?: string | null;
}

/**
 * POST /v1/capture/extract (BR-AIX-01..04, TR-AI-14, ADR 0025). Learned templates answer
 * first; the misses go to the AI in one call within the daily quotas. Only masked skeletons
 * are stored; the log line holds counts, timing and the outcome only.
 */
@Injectable()
export class CaptureService {
  private readonly logger = new Logger(CaptureService.name);

  constructor(
    @Inject(CAPTURE_EXTRACTOR) private readonly extractor: CaptureExtractor | null,
    private readonly templates: CaptureTemplatesService,
    private readonly config: AppConfig,
    private readonly clock: Clock,
  ) {}

  async extract(
    userId: string,
    rawItems: ExtractItem[],
  ): Promise<{ model: string; results: ExtractionResult[] }> {
    const items = dedupeById(rawItems).map((i) => ({
      ...i,
      title: i.title ?? null,
      channel: i.channel ?? null,
    }));
    const voter = this.templates.voterHash(userId);
    const fromTemplates: ExtractionResult[] = [];
    const misses: typeof items = [];
    for (const item of items) {
      const hit = await this.templates.answer(item.id, item);
      if (hit) fromTemplates.push(hit);
      else misses.push(item);
    }

    let model = this.config.ai.extractModel;
    const fromAi: ExtractionResult[] = [];
    let sent = 0;
    let aiFailed = false;
    if (misses.length > 0 && !this.extractor) aiFailed = true;
    if (misses.length > 0 && this.extractor) {
      // ADR 0025 quota: items over it get no answer; the phone retries them later.
      const granted = await this.templates.reserveAiReads(
        voter,
        utcDay(this.clock.now()),
        misses.length,
      );
      const send = misses.slice(0, granted);
      sent = send.length;
      if (send.length > 0) {
        const answer = await this.extractor
          .extract(
            send.map((i) => ({
              id: i.id,
              app: i.app,
              title: i.title,
              text: i.text,
              postedAt: i.postedAt ?? null,
            })),
          )
          .catch(() => null);
        if (!answer) {
          aiFailed = true;
        } else {
          model = answer.model;
          const byId = new Map(send.map((i) => [i.id, i]));
          const readings = validateExtractions([...byId.keys()], answer.results);
          for (const r of readings) {
            const templateId = await this.templates.learn(byId.get(r.id)!, r);
            fromAi.push({ ...r, source: 'ai', templateId });
          }
        }
      }
    }

    // BR-AIX-04: 503 only when nothing could be answered and the AI was needed.
    if (aiFailed && fromTemplates.length === 0) {
      this.logger.warn({ msg: 'capture_extract', items: items.length, outcome: 'ai_unavailable' });
      throw unavailable();
    }
    const learned = fromAi.filter((r) => r.templateId !== null);
    const promoted = await this.templates.markSeen(
      [...fromTemplates, ...learned].map((r) => r.templateId!),
      voter,
    );
    const order = new Map(items.map((i, n) => [i.id, n]));
    const results = [...fromTemplates, ...fromAi].sort(
      (a, b) => order.get(a.id)! - order.get(b.id)!,
    );
    this.logger.log({
      msg: 'capture_extract',
      items: items.length,
      templateHits: fromTemplates.length,
      aiSent: sent,
      overQuota: this.extractor ? misses.length - sent : 0,
      aiAnswered: fromAi.length,
      templatesLinked: learned.length,
      promoted,
      outcome: aiFailed ? 'ai_unavailable' : 'ok',
    });
    return { model, results };
  }
}

const unavailable = () => new AppError('AI_UNAVAILABLE', 'The AI reader is unavailable.');
