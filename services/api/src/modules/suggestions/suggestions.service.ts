import { Inject, Injectable } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { addDays } from '../../common/time/time.rules';
import { CATEGORY_GUESSER, CategoryGuesser } from '../ai/ai.types';
import type { CategoryType } from '../categories/categories.rules';
import { AiCategoryCacheRepository, CachedGuess } from './ai-category-cache.repository';
import { CrowdDirectoryService } from './crowd-directory.service';
import {
  AI_CACHE_DAYS,
  crowdView,
  CrowdView,
  dedupeItems,
  isAiChip,
  LookupItem,
  milliToString,
  needsAiGuess,
  validateGuesses,
} from './suggestions.rules';

export interface LookupResult {
  key: string;
  type: CategoryType;
  crowd: CrowdView | null;
  ai: { canonicalId: string; confidence: number } | null;
}

/**
 * POST /v1/suggestions/lookup (BR-CRD-02, BR-AIG-01..05, TR-AI-06..08). The phone sends
 * business keys only (BR-KEY-03); the server cannot know the class, so it trusts that.
 */
@Injectable()
export class SuggestionsService {
  constructor(
    private readonly crowd: CrowdDirectoryService,
    private readonly cache: AiCategoryCacheRepository,
    @Inject(CATEGORY_GUESSER) private readonly guesser: CategoryGuesser,
    private readonly clock: Clock,
  ) {}

  async lookup(rawItems: LookupItem[]): Promise<LookupResult[]> {
    const items = dedupeItems(rawItems);
    const crowd = await this.crowd.lookup(items);
    const crowdOf = (i: LookupItem) => crowd.get(CrowdDirectoryService.itemKey(i.key, i.type));

    const forAi = items.filter((i) => needsAiGuess(crowdOf(i)));
    const answers = await this.aiAnswers(forAi);

    return items.map((i) => {
      const cached = answers.get(CrowdDirectoryService.itemKey(i.key, i.type));
      const chip =
        cached?.canonicalId && cached.confidenceMilli !== null && isAiChip(cached.confidenceMilli)
          ? {
              canonicalId: cached.canonicalId,
              confidence: Number(milliToString(cached.confidenceMilli)),
            }
          : null;
      return { key: i.key, type: i.type, crowd: crowdView(crowdOf(i)), ai: chip };
    });
  }

  /** Cache first (30 days, BR-AIG-05); misses go to the AI in one request per type. */
  private async aiAnswers(items: LookupItem[]): Promise<Map<string, CachedGuess>> {
    const out = new Map<string, CachedGuess>();
    if (items.length === 0) return out;
    const since = addDays(this.clock.now(), -AI_CACHE_DAYS);
    for (const row of await this.cache.findFresh(items, since)) {
      out.set(CrowdDirectoryService.itemKey(row.key, row.type), row);
    }
    const misses = items.filter((i) => !out.has(CrowdDirectoryService.itemKey(i.key, i.type)));
    const byType = new Map<CategoryType, string[]>();
    for (const m of misses) byType.set(m.type, [...(byType.get(m.type) ?? []), m.key]);

    await Promise.all(
      [...byType.entries()].map(async ([type, keys]) => {
        const answer = await this.guesser.guess(type, keys).catch(() => null);
        if (!answer) return; // AI failure: no chip, never a failed request (TR-AI-04).
        const valid = validateGuesses(type, keys, answer.results);
        try {
          await this.cache.upsert(type, valid, answer.model);
        } catch {
          // The cache is an optimisation; the answers are still returned.
        }
        for (const g of valid) {
          out.set(CrowdDirectoryService.itemKey(g.key, type), {
            key: g.key,
            type,
            canonicalId: g.canonicalId,
            confidenceMilli: g.confidenceMilli,
          });
        }
      }),
    );
    return out;
  }
}
