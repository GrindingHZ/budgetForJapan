import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module';
import { CaptureController } from './capture.controller';
import { CaptureService } from './capture.service';
import { CaptureTemplatesRepository } from './capture-templates.repository';
import { CaptureTemplatesService } from './capture-templates.service';

/** AI reading of captured payment notifications (BR-AIX) and learned templates (ADR 0025). */
@Module({
  imports: [AiModule],
  controllers: [CaptureController],
  providers: [CaptureService, CaptureTemplatesRepository, CaptureTemplatesService],
  exports: [CaptureTemplatesService],
})
export class CaptureModule {}
