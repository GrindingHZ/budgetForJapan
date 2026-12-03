import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error';
import { Clock } from '../../common/time/clock';
import { isValidMonth, mytMonthOf, mytMonthRange } from '../../common/time/time.rules';
import { GroupsService } from '../groups/groups.service';
import { MediaService } from '../media/media.service';
import { LeaderboardDto } from './dto/leaderboard.dto';
import { LeaderboardRepository } from './leaderboard.repository';
import {
  isLeaderboardTab,
  leaderboardTabs,
  RankedEntry,
  rankMembers,
  rankOf,
  TOTAL_TAB,
} from './leaderboard.rules';

/** One group's rank for a user (insights fact F10). rank null = not ranked (BR-LB-04). */
export interface GroupRankDto {
  groupId: string;
  groupName: string;
  rank: number | null;
  memberCount: number;
}

/** Monthly group leaderboard (section 8, spec 13.7). */
@Injectable()
export class LeaderboardService {
  constructor(
    private readonly repo: LeaderboardRepository,
    private readonly groups: GroupsService,
    private readonly clock: Clock,
    private readonly media: MediaService,
  ) {}

  /** GET /v1/groups/{id}/leaderboard?month&tab: members only, 404 otherwise (TC-LB-08). */
  async get(
    userId: string,
    groupId: string,
    month?: string,
    tab: string = TOTAL_TAB,
  ): Promise<LeaderboardDto> {
    const current = mytMonthOf(this.clock.now());
    const m = month ?? current;
    if (!isValidMonth(m)) throw AppError.validation('month must be YYYY-MM.', { field: 'month' });
    if (!isLeaderboardTab(tab)) throw AppError.validation('Unknown tab.', { field: 'tab' });
    const group = await this.groups.groupForMember(groupId, userId);
    const entries = await this.entries(groupId, m, tab);
    return {
      groupId: group.id,
      groupName: group.name,
      month: m,
      isCurrentMonth: m === current,
      tab,
      tabs: leaderboardTabs(),
      entries: await Promise.all(
        entries.map(async (e) => ({
          user: {
            id: e.userId,
            username: e.username ?? '',
            displayName: e.displayName,
            avatarUrl: await this.media.avatarUrl(e.avatarKey),
          },
          rank: e.rank,
          ranked: e.ranked,
          total: e.total,
          isMe: e.userId === userId,
        })),
      ),
    };
  }

  /**
   * The user's Total-tab rank in each of their groups for a month (insights F10). Every group
   * is listed; rank is null when the user has no payment that month.
   */
  async ranksForUser(userId: string, month: string): Promise<GroupRankDto[]> {
    const out: GroupRankDto[] = [];
    for (const g of await this.groups.groupsOf(userId)) {
      const entries = await this.entries(g.id, month, TOTAL_TAB);
      out.push({
        groupId: g.id,
        groupName: g.name,
        rank: rankOf(entries, userId),
        memberCount: entries.length,
      });
    }
    return out;
  }

  private async entries(groupId: string, month: string, tab: string): Promise<RankedEntry[]> {
    const { start, end } = mytMonthRange(month);
    const rows = await this.repo.monthlyTotals(groupId, start, end, tab);
    return rankMembers(
      rows.map((r) => ({
        userId: r.id,
        username: r.username,
        displayName: r.display_name,
        avatarKey: r.avatar_key,
        ranked: r.ranked,
        total: r.total,
      })),
    );
  }
}
