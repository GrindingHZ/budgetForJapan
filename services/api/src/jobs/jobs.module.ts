import { DynamicModule, Module } from '@nestjs/common';
import { coreImports } from '../app.module';
import { AppConfig } from '../config/app-config';
import { JobServicesModule } from './job-services.module';

/** Application context for running one job by hand (no HTTP server). */
@Module({})
export class JobsModule {
  static register(config: AppConfig): DynamicModule {
    return {
      module: JobsModule,
      imports: [...coreImports({ config }), JobServicesModule],
    };
  }
}
