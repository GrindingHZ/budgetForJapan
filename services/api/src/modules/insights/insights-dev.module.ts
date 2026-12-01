import { Module } from '@nestjs/common';
import { InsightsDevController } from './insights-dev.controller';
import { InsightsModule } from './insights.module';

/** POST /v1/dev/insights/{month}/generate. Imported only when AppConfig.isDevAuth. */
@Module({ imports: [InsightsModule], controllers: [InsightsDevController] })
export class InsightsDevModule {}
