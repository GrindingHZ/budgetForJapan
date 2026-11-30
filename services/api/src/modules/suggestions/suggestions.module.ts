import { Module } from '@nestjs/common';
import { AiModule } from '../ai/ai.module';
import { AiCategoryCacheRepository } from './ai-category-cache.repository';
import { CrowdDirectoryRepository } from './crowd-directory.repository';
import { CrowdDirectoryService } from './crowd-directory.service';
import { SuggestionsController } from './suggestions.controller';
import { SuggestionsService } from './suggestions.service';

/** Crowd directory (BR-CRD), AI category guess (BR-AIG) and the lookup endpoint. */
@Module({
  imports: [AiModule],
  controllers: [SuggestionsController],
  providers: [
    CrowdDirectoryRepository,
    CrowdDirectoryService,
    AiCategoryCacheRepository,
    SuggestionsService,
  ],
  exports: [CrowdDirectoryService, SuggestionsService],
})
export class SuggestionsModule {}
