import { Injectable, Logger } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { CaptureTemplatesService } from '../capture/capture-templates.service';
import { CategoriesService } from '../categories/categories.service';
import { GroupsService } from '../groups/groups.service';
import { ObjectStorage } from '../media/object-storage';
import { CrowdDirectoryService } from '../suggestions/crowd-directory.service';
import { AccountResetDto } from './dto/me.dto';
import { User } from './entities/user.entity';
import { UsersRepository } from './users.repository';
import { UsersService } from './users.service';

export interface ResetReport {
  userId: string;
  objectsDeleted: number;
  votesRemoved: number;
  templateMarksRemoved: number;
  groupsTransferred: number;
  groupsDeleted: number;
  rowsDeleted: Record<string, number>;
}

/**
 * Developer options → Delete all data (POST /v1/me/reset): the account stays as if it had just
 * signed up (same Clerk user, username, display name, consent and friend code), everything else
 * goes. The pieces of AccountDeletionService, in its order: S3 photos first (post photos under
 * posts/{userId}/, profile photos under avatars/{userId}/), so a failure leaves the rows for a
 * retry; then one transaction under the sync push lock, so a push of the same user cannot
 * interleave: owned groups are handed over, crowd votes and template seen marks and votes removed, the user's rows deleted, the
 * sync watermark raised past them (other devices re-pull) and the default categories seeded
 * again after it. Plan targets go too; the phone falls back to 50/30/20.
 */
@Injectable()
export class AccountResetService {
  private readonly logger = new Logger(AccountResetService.name);

  constructor(
    private readonly repo: UsersRepository,
    private readonly users: UsersService,
    private readonly groups: GroupsService,
    private readonly crowd: CrowdDirectoryService,
    private readonly captureTemplates: CaptureTemplatesService,
    private readonly categories: CategoriesService,
    private readonly storage: ObjectStorage,
    private readonly clock: Clock,
  ) {}

  async reset(user: User): Promise<AccountResetDto> {
    const objectsDeleted =
      (await this.storage.deletePrefix(`posts/${user.id}/`)) +
      (await this.storage.deletePrefix(`avatars/${user.id}/`));
    const { handOver, votesRemoved, templateMarksRemoved, rowsDeleted } =
      await this.repo.transaction(async (m) => {
        await this.repo.lockUserData(user.id, m);
        const handOver = await this.groups.handOverOwnedGroups(user.id, m);
        const votesRemoved = await this.crowd.removeAllVotes(user.id, m);
        const templateMarksRemoved = await this.captureTemplates.removeVoter(user.id, m);
        const rowsDeleted = await this.repo.deleteUserData(user.id, m);
        await this.repo.raiseSyncWatermark(user.id, m);
        await this.categories.ensureDefaults(user.id, m);
        return { handOver, votesRemoved, templateMarksRemoved, rowsDeleted };
      });
    user.avatarKey = null;
    const report: ResetReport = {
      userId: user.id,
      objectsDeleted,
      votesRemoved,
      templateMarksRemoved,
      groupsTransferred: handOver.transferred.length,
      groupsDeleted: handOver.deleted.length,
      rowsDeleted,
    };
    this.logger.log(report, 'Account data reset');
    return {
      me: await this.users.toMe(user),
      objectsDeleted,
      groupsTransferred: report.groupsTransferred,
      groupsDeleted: report.groupsDeleted,
      resetAt: this.clock.now().toISOString(),
    };
  }
}
