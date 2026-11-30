/**
 * Rows as they go into Postgres (snake_case columns of the initial migration). Timestamps are
 * ISO-8601 UTC strings, money is a 2-decimal string. change_seq is not here: the database
 * assigns it from sync_change_seq in insert order.
 */

export interface UserRow {
  id: string;
  clerk_user_id: string;
  email: string;
  username: string;
  display_name: string;
  username_changed_at: null;
  previous_username: null;
  consent_version: string;
  consent_at: string;
  friend_code: string;
  deletion_requested_at: null;
  status: 'active';
  created_at: string;
  updated_at: string;
}

interface SyncedCols {
  client_updated_at: string;
  device_id: string;
  version: number;
  deleted_at: null;
  created_at: string;
  updated_at: string;
}

export interface CategoryRow extends SyncedCols {
  user_id: string;
  id: string;
  name: string;
  type: 'spent' | 'received';
  bucket: 'needs' | 'wants' | 'savings' | null;
  counts_as_income: boolean;
  canonical_id: string | null;
  color_hex: string;
  is_default: boolean;
  archived: boolean;
  sort_order: number;
}

export interface PlanTargetRow extends SyncedCols {
  user_id: string;
  id: 'plan';
  needs_pct: number;
  wants_pct: number;
  savings_pct: number;
}

export interface MyAccountRow extends SyncedCols {
  user_id: string;
  id: string;
  counterparty_key: string;
  label: string;
}

export interface PaymentRow extends SyncedCols {
  id: string;
  user_id: string;
  amount: string;
  currency: 'MYR';
  type: 'spent' | 'received';
  own_transfer: boolean;
  counterparty_name: string;
  counterparty_key: string;
  counterparty_class: 'business' | 'person' | 'unknown';
  category_id: string | null;
  note: string | null;
  paid_at: string;
  source: 'notification' | 'manual';
  source_package: string | null;
  raw_notification_text: string | null;
  notification_key: string | null;
  dedup_key: string;
  capture_format: 'known' | 'unknown';
  edited: boolean;
  hidden_from_leaderboards: boolean;
}

export interface CrowdVoteRow {
  voter_hash: string;
  counterparty_key: string;
  type: 'spent' | 'received';
  canonical_id: string;
  created_at: string;
  updated_at: string;
}

export interface CrowdDirectoryRow {
  counterparty_key: string;
  type: 'spent' | 'received';
  canonical_id: string;
  votes: number;
  created_at: string;
  updated_at: string;
}

export interface FriendshipRow {
  user_a_id: string;
  user_b_id: string;
  created_at: string;
  updated_at: string;
}

export interface FriendRequestRow {
  id: string;
  from_user_id: string;
  to_user_id: string;
  status: 'pending' | 'declined';
  decided_at: string | null;
  created_at: string;
  updated_at: string;
}

export interface BlockRow {
  blocker_id: string;
  blocked_id: string;
  created_at: string;
  updated_at: string;
}

export interface GroupRow {
  id: string;
  name: string;
  owner_id: string;
  code: string;
  code_created_at: string;
  created_at: string;
  updated_at: string;
}

export interface GroupMemberRow {
  group_id: string;
  user_id: string;
  joined_at: string;
  created_at: string;
  updated_at: string;
}

export interface PostRow {
  id: string;
  author_id: string;
  payment_id: string;
  amount: string;
  currency: 'MYR';
  type: 'spent' | 'received';
  counterparty_name: string;
  category_name: string | null;
  category_canonical_id: string | null;
  color_hex: string | null;
  paid_on: string;
  caption: string | null;
  photo_key: string | null;
  deleted_at: null;
  created_at: string;
  updated_at: string;
}

export interface PostAudienceRow {
  post_id: string;
  audience: 'friends' | 'group';
  group_id: string | null;
  created_at: string;
  updated_at: string;
}

export interface ReactionRow {
  post_id: string;
  user_id: string;
  kind: 'like' | 'wow' | 'same' | 'ouch' | 'smart';
  created_at: string;
  updated_at: string;
}

export interface NotificationSettingRow {
  user_id: string;
  event: string;
  enabled: boolean;
  created_at: string;
  updated_at: string;
}

/** Insert order respects foreign keys. */
export interface Tables {
  users: UserRow[];
  categories: CategoryRow[];
  plan_targets: PlanTargetRow[];
  my_accounts: MyAccountRow[];
  payments: PaymentRow[];
  crowd_votes: CrowdVoteRow[];
  crowd_directory: CrowdDirectoryRow[];
  friendships: FriendshipRow[];
  friend_requests: FriendRequestRow[];
  blocks: BlockRow[];
  groups: GroupRow[];
  group_members: GroupMemberRow[];
  posts: PostRow[];
  post_audiences: PostAudienceRow[];
  reactions: ReactionRow[];
  notification_settings: NotificationSettingRow[];
}

export const TABLE_ORDER: readonly (keyof Tables)[] = [
  'users', 'categories', 'plan_targets', 'my_accounts', 'payments', 'crowd_votes',
  'crowd_directory', 'friendships', 'friend_requests', 'blocks', 'groups', 'group_members',
  'posts', 'post_audiences', 'reactions', 'notification_settings',
];

export interface Photo {
  key: string;
  postId: string;
  sha256: string;
  bytes: Uint8Array;
}

export interface Snapshot {
  meta: {
    generator: string;
    seed: number;
    now: string;
    months: string[];
    crowdHashSecretIsDefault: boolean;
  };
  tables: Tables;
  photos: Photo[];
}
