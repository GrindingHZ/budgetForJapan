import { Module } from '@nestjs/common';
import { InsightsModule } from '../modules/insights/insights.module';
import { SyncModule } from '../modules/sync/sync.module';
import { UsersModule } from '../modules/users/users.module';
import { CleanupRepository } from './cleanup/cleanup.repository';
import { CleanupService } from './cleanup/cleanup.service';

/** The services the jobs run, for the in-process scheduler and the by-hand entry points. */
@Module({
  imports: [SyncModule, UsersModule, InsightsModule],
  providers: [CleanupRepository, CleanupService],
  exports: [CleanupService, UsersModule, InsightsModule],
})
export class JobServicesModule {}
