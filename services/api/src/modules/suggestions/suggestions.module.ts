import { Module } from '@nestjs/common';
import { CrowdDirectoryRepository } from './crowd-directory.repository';
import { CrowdDirectoryService } from './crowd-directory.service';

/** Crowd directory now; the lookup controller and AI guesser are added in P4. */
@Module({
  providers: [CrowdDirectoryRepository, CrowdDirectoryService],
  exports: [CrowdDirectoryService],
})
export class SuggestionsModule {}
