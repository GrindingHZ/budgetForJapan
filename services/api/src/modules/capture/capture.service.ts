import { Inject, Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error';
import { CAPTURE_EXTRACTOR, type CaptureExtractor } from '../ai/ai.types';
import { dedupeById, Extraction, validateExtractions } from './capture.rules';

export interface ExtractItem {
  id: string;
  app: string;
  title?: string | null;
  text: string;
  postedAt?: string;
}

/**
 * POST /v1/capture/extract (BR-AIX-01..04, TR-AI-14). One AI call per request. Nothing of the
 * notifications is stored or logged; the log line holds counts, timing and the outcome only.
 */
@Injectable()
export class CaptureService {
  private readonly logger = new Logger(CaptureService.name);

  constructor(@Inject(CAPTURE_EXTRACTOR) private readonly extractor: CaptureExtractor | null) {}

  async extract(rawItems: ExtractItem[]): Promise<{ model: string; results: Extraction[] }> {
    // BR-AIX-04: no reader or no answer is a 503; the phone keeps its own reading.
    if (!this.extractor) throw unavailable();
    const items = dedupeById(rawItems);
    const answer = await this.extractor
      .extract(
        items.map((i) => ({
          id: i.id,
          app: i.app,
          title: i.title ?? null,
          text: i.text,
          postedAt: i.postedAt ?? null,
        })),
      )
      .catch(() => null);
    if (!answer) throw unavailable();
    const results = validateExtractions(
      items.map((i) => i.id),
      answer.results,
    );
    this.logger.log({ msg: 'capture_extract', items: items.length, answered: results.length });
    return { model: answer.model, results };
  }
}

const unavailable = () => new AppError('AI_UNAVAILABLE', 'The AI reader is unavailable.');
