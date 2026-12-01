import { DynamicModule, Module } from '@nestjs/common';
import { coreImports } from '../app.module';
import { AppConfig } from '../config/app-config';
import { InsightsModule } from '../modules/insights/insights.module';
import { SyncModule } from '../modules/sync/sync.module';
import { UsersModule } from '../modules/users/users.module';
import { CleanupRepository } from './cleanup/cleanup.repository';
import { CleanupService } from './cleanup/cleanup.service';

/** Application context for one-off job tasks (no HTTP server). */
@Module({})
export class JobsModule {
  static register(config: AppConfig): DynamicModule {
    return {
      module: JobsModule,
      imports: [...coreImports({ config }), SyncModule, UsersModule, InsightsModule],
      providers: [CleanupRepository, CleanupService],
      exports: [CleanupService],
    };
  }
}
