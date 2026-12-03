import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module';
import { CaptureController } from './capture.controller';
import { CaptureService } from './capture.service';

/** AI reading of captured payment notifications (BR-AIX). */
@Module({
  imports: [AiModule],
  controllers: [CaptureController],
  providers: [CaptureService],
})
export class CaptureModule {}
