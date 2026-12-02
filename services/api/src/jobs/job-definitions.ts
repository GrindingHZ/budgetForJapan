import { Type } from '@nestjs/common';
import { InsightsService } from '../modules/insights/insights.service';
import { AccountDeletionService } from '../modules/users/account-deletion.service';
import { CleanupService } from './cleanup/cleanup.service';

export interface JobDefinition<S, T> {
  /** Also the advisory lock name. */
  name: string;
  service: Type<S>;
  run: (service: S) => Promise<T>;
}

/** Builds the previous MYT month's insights. */
export const INSIGHTS_MONTHLY: JobDefinition<InsightsService, unknown> = {
  name: 'insights-monthly',
  service: InsightsService,
  run: (s) => s.runMonthlyJob(),
};

export const CLEANUP_DAILY: JobDefinition<CleanupService, unknown> = {
  name: 'cleanup-daily',
  service: CleanupService,
  run: (s) => s.run(),
};

export const ACCOUNT_DELETION: JobDefinition<AccountDeletionService, unknown> = {
  name: 'account-deletion',
  service: AccountDeletionService,
  run: async (s) => ({ deleted: (await s.processPending()).length }),
};
