import { AiUsage } from '../modules/capture/entities/ai-usage.entity';
import { CaptureChannelStat } from '../modules/capture/entities/capture-channel-stat.entity';
import { CaptureTemplateSeen } from '../modules/capture/entities/capture-template-seen.entity';
import { CaptureTemplateVote } from '../modules/capture/entities/capture-template-vote.entity';
import { CaptureTemplate } from '../modules/capture/entities/capture-template.entity';
import { Category } from '../modules/categories/entities/category.entity';
import { Block } from '../modules/friends/entities/block.entity';
import { FriendRequest } from '../modules/friends/entities/friend-request.entity';
import { Friendship } from '../modules/friends/entities/friendship.entity';
import { GroupMember } from '../modules/groups/entities/group-member.entity';
import { Group } from '../modules/groups/entities/group.entity';
import { JoinRequest } from '../modules/groups/entities/join-request.entity';
import { RemovedNotice } from '../modules/groups/entities/removed-notice.entity';
import { Insight } from '../modules/insights/entities/insight.entity';
import { PushThrottle } from '../modules/notifications/entities/push-throttle.entity';
import { UserNotification } from '../modules/notifications/entities/user-notification.entity';
import { Payment } from '../modules/payments/entities/payment.entity';
import { PostAudience } from '../modules/posts/entities/post-audience.entity';
import { Post } from '../modules/posts/entities/post.entity';
import { Reaction } from '../modules/posts/entities/reaction.entity';
import { CrowdDirectoryEntry } from '../modules/suggestions/entities/crowd-directory-entry.entity';
import { CrowdVote } from '../modules/suggestions/entities/crowd-vote.entity';
import { CounterpartyOverride } from '../modules/sync/entities/counterparty-override.entity';
import { MyAccount } from '../modules/sync/entities/my-account.entity';
import { PlanTarget } from '../modules/sync/entities/plan-target.entity';
import { SyncWatermark } from '../modules/sync/entities/sync-watermark.entity';
import { NotificationSetting } from '../modules/users/entities/notification-setting.entity';
import { User } from '../modules/users/entities/user.entity';

/** Every entity, registered explicitly (no globs, so dist and ts-node behave the same). */
export const ENTITIES = [
  User,
  NotificationSetting,
  Payment,
  Category,
  PlanTarget,
  MyAccount,
  CounterpartyOverride,
  SyncWatermark,
  CrowdVote,
  CrowdDirectoryEntry,
  FriendRequest,
  Friendship,
  Block,
  Group,
  GroupMember,
  JoinRequest,
  RemovedNotice,
  Post,
  PostAudience,
  Reaction,
  Insight,
  PushThrottle,
  UserNotification,
  CaptureTemplate,
  CaptureTemplateSeen,
  CaptureTemplateVote,
  CaptureChannelStat,
  AiUsage,
];
