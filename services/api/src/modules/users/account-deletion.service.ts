import { Injectable, Logger } from '@nestjs/common';
import { ClerkGateway } from '../auth/clerk/clerk.gateway';
import { CaptureTemplatesService } from '../capture/capture-templates.service';
import { GroupsService } from '../groups/groups.service';
import { ObjectStorage } from '../media/object-storage';
import { CrowdDirectoryService } from '../suggestions/crowd-directory.service';
import { User } from './entities/user.entity';
import { UsersRepository } from './users.repository';

export interface DeletionReport {
  userId: string;
  objectsDeleted: number;
  votesRemoved: number;
  templateMarksRemoved: number;
  groupsTransferred: number;
  groupsDeleted: number;
}

/**
 * BR-ACC-08 / TC-DEL-01: deletes everything of users with status = deleting. External data
 * (S3 photos, the Clerk user) goes first, so a failure leaves the row for the next run. Then
 * one transaction hands owned groups over, removes crowd votes and template seen marks and votes
 * (they hold only a hash, so no cascade reaches them; ADR 0025) and deletes the user row; every other table cascades from users:
 * posts (+ audiences and others' reactions on them), the user's reactions, friendships, friend
 * requests both ways, blocks both ways, group memberships, join requests, removed notices,
 * notification inbox, settings and insights. Post photos live under posts/{userId}/ in S3,
 * profile photos under avatars/{userId}/.
 */
@Injectable()
export class AccountDeletionService {
  private readonly logger = new Logger(AccountDeletionService.name);

  constructor(
    private readonly repo: UsersRepository,
    private readonly groups: GroupsService,
    private readonly crowd: CrowdDirectoryService,
    private readonly captureTemplates: CaptureTemplatesService,
    private readonly storage: ObjectStorage,
    private readonly clerk: ClerkGateway,
  ) {}

  async processPending(batchSize = 50): Promise<DeletionReport[]> {
    const reports: DeletionReport[] = [];
    for (const user of await this.repo.listDeleting(batchSize)) {
      try {
        reports.push(await this.deleteAccount(user));
      } catch (err) {
        this.logger.error(
          { userId: user.id, err: err instanceof Error ? err.message : String(err) },
          'Account deletion failed; will retry next run',
        );
      }
    }
    return reports;
  }

  async deleteAccount(user: User): Promise<DeletionReport> {
    const objectsDeleted =
      (await this.storage.deletePrefix(`posts/${user.id}/`)) +
      (await this.storage.deletePrefix(`avatars/${user.id}/`));
    if (!user.clerkUserId.startsWith('dev_')) await this.clerk.deleteUser(user.clerkUserId);
    const { votesRemoved, templateMarksRemoved, handOver } = await this.repo.transaction(
      async (m) => {
        const handOver = await this.groups.handOverOwnedGroups(user.id, m);
        const votesRemoved = await this.crowd.removeAllVotes(user.id, m);
        const templateMarksRemoved = await this.captureTemplates.removeVoter(user.id, m);
        await this.repo.deleteUser(user.id, m);
        return { votesRemoved, templateMarksRemoved, handOver };
      },
    );
    const report: DeletionReport = {
      userId: user.id,
      objectsDeleted,
      votesRemoved,
      templateMarksRemoved,
      groupsTransferred: handOver.transferred.length,
      groupsDeleted: handOver.deleted.length,
    };
    this.logger.log(report, 'Account deleted');
    return report;
  }
}
