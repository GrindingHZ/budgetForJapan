import { Injectable } from '@nestjs/common';
import type { CategoryType } from '../categories/categories.rules';
import { CrowdDirectoryService } from './crowd-directory.service';
import { crowdView, CrowdView, dedupeItems, LookupItem } from './suggestions.rules';

export interface LookupResult {
  key: string;
  type: CategoryType;
  crowd: CrowdView | null;
}

/**
 * POST /v1/suggestions/lookup (BR-CRD-02). The phone sends business keys only (BR-KEY-03); the
 * server cannot know the class, so it trusts that. The AI reading of a payment comes from
 * POST /v1/capture/extract (BR-AIX).
 */
@Injectable()
export class SuggestionsService {
  constructor(private readonly crowd: CrowdDirectoryService) {}

  async lookup(rawItems: LookupItem[]): Promise<LookupResult[]> {
    const items = dedupeItems(rawItems);
    const crowd = await this.crowd.lookup(items);
    return items.map((i) => ({
      key: i.key,
      type: i.type,
      crowd: crowdView(crowd.get(CrowdDirectoryService.itemKey(i.key, i.type))),
    }));
  }
}
