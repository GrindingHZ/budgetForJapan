import type { GroupRank } from './facts.rules';

/**
 * What insights need from other modules, as small ports so the rules and service tests do
 * not depend on them. Wired in InsightsModule to NotificationsService and LeaderboardService.
 */

export const INSIGHT_NOTIFIER = Symbol('INSIGHT_NOTIFIER');

export interface InsightNotifier {
  /** "Your <month> summary is ready" (spec 7.5). Never throws for push failures. */
  notify(
    event: 'insight_ready',
    recipientUserIds: readonly string[],
    payload: { month: string },
  ): Promise<unknown>;
}

export const GROUP_RANKS = Symbol('GROUP_RANKS');

export interface GroupRanksSource {
  /** The user's rank in each of their groups for the month, Total tab (F10). */
  ranksForUser(userId: string, month: string): Promise<GroupRank[]>;
}
