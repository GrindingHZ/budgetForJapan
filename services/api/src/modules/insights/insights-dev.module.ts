import { Module } from '@nestjs/common';
import { InsightsDevController } from './insights-dev.controller';
import { InsightsModule } from './insights.module';

/** Imported only with the e2e test seam AppConfig.devAuth. */
@Module({ imports: [InsightsModule], controllers: [InsightsDevController] })
export class InsightsDevModule {}
