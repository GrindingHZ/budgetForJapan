import { Initial1764460800000 } from './1764460800000-Initial';
import { PushThrottles1764547200000 } from './1764547200000-PushThrottles';
import { RowLevelSecurity1764633600000 } from './1764633600000-RowLevelSecurity';
import { NotificationInbox1764720000000 } from './1764720000000-NotificationInbox';
import { FewerCategories1764806400000 } from './1764806400000-FewerCategories';
import { DropAiCategoryCache1764892800000 } from './1764892800000-DropAiCategoryCache';
import { UserAvatars1764979200000 } from './1764979200000-UserAvatars';
import { LearnedTemplates1765065600000 } from './1765065600000-LearnedTemplates';

/** Ordered list of migrations (explicit, so dist and ts-node behave the same). */
export const MIGRATIONS = [
  Initial1764460800000,
  PushThrottles1764547200000,
  RowLevelSecurity1764633600000,
  NotificationInbox1764720000000,
  FewerCategories1764806400000,
  DropAiCategoryCache1764892800000,
  UserAvatars1764979200000,
  LearnedTemplates1765065600000,
];
