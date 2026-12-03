import { Module } from '@nestjs/common';
import { CrowdDirectoryRepository } from './crowd-directory.repository';
import { CrowdDirectoryService } from './crowd-directory.service';
import { SuggestionsController } from './suggestions.controller';
import { SuggestionsService } from './suggestions.service';

/** Crowd directory (BR-CRD) and the lookup endpoint. */
@Module({
  controllers: [SuggestionsController],
  providers: [CrowdDirectoryRepository, CrowdDirectoryService, SuggestionsService],
  exports: [CrowdDirectoryService, SuggestionsService],
})
export class SuggestionsModule {}
