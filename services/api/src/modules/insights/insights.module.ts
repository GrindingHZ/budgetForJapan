import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module';
import { LeaderboardModule } from '../leaderboard/leaderboard.module';
import { LeaderboardService } from '../leaderboard/leaderboard.service';
import { NotificationsModule } from '../notifications/notifications.module';
import { NotificationsService } from '../notifications/notifications.service';
import { InsightsController } from './insights.controller';
import { GROUP_RANKS, INSIGHT_NOTIFIER } from './insights.ports';
import { InsightsRepository } from './insights.repository';
import { InsightsService } from './insights.service';

/** Monthly insights (spec 9): fact rules, AI summary with validation, job, endpoints. */
@Module({
  imports: [AiModule, NotificationsModule, LeaderboardModule],
  controllers: [InsightsController],
  providers: [
    InsightsRepository,
    InsightsService,
    { provide: INSIGHT_NOTIFIER, useExisting: NotificationsService },
    { provide: GROUP_RANKS, useExisting: LeaderboardService },
  ],
  exports: [InsightsService],
})
export class InsightsModule {}
