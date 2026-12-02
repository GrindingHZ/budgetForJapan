import { Injectable, Logger, Module } from '@nestjs/common';
import { ModuleRef } from '@nestjs/core';
import { Cron, ScheduleModule } from '@nestjs/schedule';
import { DataSource } from 'typeorm';
import {
  ACCOUNT_DELETION,
  CLEANUP_DAILY,
  INSIGHTS_MONTHLY,
  JobDefinition,
} from './job-definitions';
import { withAdvisoryLock } from './advisory-lock';
import { JobServicesModule } from './job-services.module';

export const JOB_TIME_ZONE = 'Asia/Kuala_Lumpur';

/**
 * Runs the jobs inside the API process. Every instance schedules them; the advisory lock lets
 * only one run each time.
 */
@Injectable()
export class JobScheduler {
  private readonly logger = new Logger(JobScheduler.name);

  constructor(
    private readonly dataSource: DataSource,
    private readonly moduleRef: ModuleRef,
  ) {}

  @Cron('30 0 1 * *', { name: INSIGHTS_MONTHLY.name, timeZone: JOB_TIME_ZONE })
  insightsMonthly(): Promise<void> {
    return this.run(INSIGHTS_MONTHLY);
  }

  @Cron('0 3 * * *', { name: CLEANUP_DAILY.name, timeZone: JOB_TIME_ZONE })
  cleanupDaily(): Promise<void> {
    return this.run(CLEANUP_DAILY);
  }

  @Cron('*/15 * * * *', { name: ACCOUNT_DELETION.name, timeZone: JOB_TIME_ZONE })
  accountDeletion(): Promise<void> {
    return this.run(ACCOUNT_DELETION);
  }

  async run<S, T>(job: JobDefinition<S, T>): Promise<void> {
    try {
      const service = this.moduleRef.get(job.service, { strict: false });
      const outcome = await withAdvisoryLock(this.dataSource, job.name, () => job.run(service));
      this.logger.log(
        outcome.ran
          ? `${job.name} done ${JSON.stringify(outcome.result)}`
          : `${job.name} already running elsewhere; skipped`,
      );
    } catch (err) {
      this.logger.error(
        `${job.name} failed: ${err instanceof Error ? (err.stack ?? err.message) : String(err)}`,
      );
    }
  }
}

@Module({
  imports: [ScheduleModule.forRoot(), JobServicesModule],
  providers: [JobScheduler],
})
export class JobSchedulerModule {}
