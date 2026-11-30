import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Initial schema: every table of spec 13.5 plus sync_watermarks (TR-SYN-06) and the
 * sync_change_seq sequence. Enum-like text columns have CHECK constraints; user-owned rows
 * cascade on user delete so account deletion (BR-ACC-08) is one DELETE after group hand-over.
 */
export class Initial1764460800000 implements MigrationInterface {
  name = 'Initial1764460800000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`CREATE EXTENSION IF NOT EXISTS citext`);
    await q.query(`CREATE SEQUENCE sync_change_seq AS bigint START WITH 1 INCREMENT BY 1`);

    const ts = `created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()`;
    const synced = `client_updated_at timestamptz NOT NULL,
      device_id text NOT NULL,
      version integer NOT NULL DEFAULT 1,
      change_seq bigint NOT NULL DEFAULT nextval('sync_change_seq'),
      deleted_at timestamptz NULL`;
    const userFk = (col = 'user_id') =>
      `FOREIGN KEY (${col}) REFERENCES users(id) ON DELETE CASCADE`;

    await q.query(`
      CREATE TABLE users (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        clerk_user_id text NOT NULL,
        email text NULL,
        username citext NULL,
        display_name text NOT NULL,
        username_changed_at timestamptz NULL,
        previous_username citext NULL,
        consent_version text NULL,
        consent_at timestamptz NULL,
        friend_code text NOT NULL,
        deletion_requested_at timestamptz NULL,
        status text NOT NULL DEFAULT 'active',
        ${ts},
        CONSTRAINT uq_users_clerk_user_id UNIQUE (clerk_user_id),
        CONSTRAINT uq_users_username UNIQUE (username),
        CONSTRAINT uq_users_friend_code UNIQUE (friend_code),
        CONSTRAINT ck_users_status CHECK (status IN ('active', 'deleting')),
        CONSTRAINT ck_users_username CHECK (username IS NULL OR username ~ '^[a-z][a-z0-9_.]{2,19}$'),
        CONSTRAINT ck_users_display_name CHECK (char_length(display_name) BETWEEN 1 AND 40)
      )`);
    await q.query(
      `CREATE INDEX ix_users_previous_username ON users (previous_username) WHERE previous_username IS NOT NULL`,
    );
    await q.query(`CREATE INDEX ix_users_status ON users (status) WHERE status <> 'active'`);

    await q.query(`
      CREATE TABLE devices (
        id text PRIMARY KEY,
        user_id uuid NOT NULL,
        fcm_token text NULL,
        app_version text NULL,
        last_seen_at timestamptz NOT NULL DEFAULT now(),
        ${ts},
        CONSTRAINT uq_devices_fcm_token UNIQUE (fcm_token),
        CONSTRAINT fk_devices_user ${userFk()}
      )`);
    await q.query(`CREATE INDEX ix_devices_user_id ON devices (user_id)`);

    await q.query(`
      CREATE TABLE payments (
        id uuid PRIMARY KEY,
        user_id uuid NOT NULL,
        amount numeric(14,2) NOT NULL,
        currency text NOT NULL DEFAULT 'MYR',
        type text NOT NULL,
        own_transfer boolean NOT NULL DEFAULT false,
        counterparty_name text NOT NULL,
        counterparty_key text NOT NULL,
        counterparty_class text NOT NULL,
        category_id text NULL,
        note text NULL,
        paid_at timestamptz NOT NULL,
        source text NOT NULL,
        source_package text NULL,
        raw_notification_text text NULL,
        notification_key text NULL,
        dedup_key text NOT NULL,
        capture_format text NOT NULL,
        edited boolean NOT NULL DEFAULT false,
        hidden_from_leaderboards boolean NOT NULL DEFAULT false,
        ${synced},
        ${ts},
        CONSTRAINT fk_payments_user ${userFk()},
        CONSTRAINT ck_payments_amount CHECK (amount > 0),
        CONSTRAINT ck_payments_currency CHECK (currency = 'MYR'),
        CONSTRAINT ck_payments_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_payments_class CHECK (counterparty_class IN ('business', 'person', 'unknown')),
        CONSTRAINT ck_payments_source CHECK (source IN ('notification', 'manual')),
        CONSTRAINT ck_payments_capture_format CHECK (capture_format IN ('known', 'unknown')),
        CONSTRAINT ck_payments_raw_text CHECK (raw_notification_text IS NULL OR char_length(raw_notification_text) <= 4000),
        CONSTRAINT ck_payments_counterparty_name CHECK (char_length(counterparty_name) <= 120)
      )`);
    await q.query(`CREATE INDEX ix_payments_user_paid_at ON payments (user_id, paid_at)`);
    await q.query(`CREATE INDEX ix_payments_user_change_seq ON payments (user_id, change_seq)`);
    await q.query(
      `CREATE INDEX ix_payments_business_key ON payments (counterparty_key, type) WHERE counterparty_class = 'business'`,
    );
    await q.query(
      `CREATE INDEX ix_payments_user_key ON payments (user_id, counterparty_key, type)`,
    );
    await q.query(
      `CREATE INDEX ix_payments_tombstones ON payments (deleted_at) WHERE deleted_at IS NOT NULL`,
    );

    await q.query(`
      CREATE TABLE categories (
        user_id uuid NOT NULL,
        id text NOT NULL,
        name text NOT NULL,
        type text NOT NULL,
        bucket text NULL,
        counts_as_income boolean NOT NULL DEFAULT false,
        canonical_id text NULL,
        color_hex text NOT NULL,
        is_default boolean NOT NULL DEFAULT false,
        archived boolean NOT NULL DEFAULT false,
        sort_order integer NOT NULL DEFAULT 0,
        ${synced},
        ${ts},
        CONSTRAINT pk_categories PRIMARY KEY (user_id, id),
        CONSTRAINT fk_categories_user ${userFk()},
        CONSTRAINT ck_categories_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_categories_bucket CHECK (
          (type = 'spent' AND bucket IN ('needs', 'wants', 'savings')) OR (type = 'received' AND bucket IS NULL)),
        CONSTRAINT ck_categories_name CHECK (char_length(name) BETWEEN 1 AND 30),
        CONSTRAINT ck_categories_color CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$')
      )`);
    await q.query(`CREATE INDEX ix_categories_user_change_seq ON categories (user_id, change_seq)`);

    await q.query(`
      CREATE TABLE plan_targets (
        user_id uuid NOT NULL,
        id text NOT NULL,
        needs_pct integer NOT NULL,
        wants_pct integer NOT NULL,
        savings_pct integer NOT NULL,
        ${synced},
        ${ts},
        CONSTRAINT pk_plan_targets PRIMARY KEY (user_id, id),
        CONSTRAINT fk_plan_targets_user ${userFk()},
        CONSTRAINT ck_plan_targets_id CHECK (id = 'plan'),
        CONSTRAINT ck_plan_targets_range CHECK (
          needs_pct BETWEEN 0 AND 100 AND wants_pct BETWEEN 0 AND 100 AND savings_pct BETWEEN 0 AND 100),
        CONSTRAINT ck_plan_targets_sum CHECK (needs_pct + wants_pct + savings_pct = 100)
      )`);
    await q.query(
      `CREATE INDEX ix_plan_targets_user_change_seq ON plan_targets (user_id, change_seq)`,
    );

    await q.query(`
      CREATE TABLE my_accounts (
        user_id uuid NOT NULL,
        id text NOT NULL,
        counterparty_key text NOT NULL,
        label text NOT NULL,
        ${synced},
        ${ts},
        CONSTRAINT pk_my_accounts PRIMARY KEY (user_id, id),
        CONSTRAINT fk_my_accounts_user ${userFk()}
      )`);
    await q.query(
      `CREATE INDEX ix_my_accounts_user_change_seq ON my_accounts (user_id, change_seq)`,
    );

    await q.query(`
      CREATE TABLE counterparty_overrides (
        user_id uuid NOT NULL,
        counterparty_key text NOT NULL,
        class text NOT NULL,
        ${synced},
        ${ts},
        CONSTRAINT pk_counterparty_overrides PRIMARY KEY (user_id, counterparty_key),
        CONSTRAINT fk_counterparty_overrides_user ${userFk()},
        CONSTRAINT ck_counterparty_overrides_class CHECK (class IN ('business', 'person'))
      )`);
    await q.query(
      `CREATE INDEX ix_counterparty_overrides_user_change_seq ON counterparty_overrides (user_id, change_seq)`,
    );

    await q.query(`
      CREATE TABLE sync_watermarks (
        user_id uuid PRIMARY KEY,
        purged_through_seq bigint NOT NULL,
        ${ts},
        CONSTRAINT fk_sync_watermarks_user ${userFk()}
      )`);

    await q.query(`
      CREATE TABLE crowd_votes (
        voter_hash text NOT NULL,
        counterparty_key text NOT NULL,
        type text NOT NULL,
        canonical_id text NOT NULL,
        ${ts},
        CONSTRAINT pk_crowd_votes PRIMARY KEY (voter_hash, counterparty_key, type),
        CONSTRAINT ck_crowd_votes_type CHECK (type IN ('spent', 'received'))
      )`);
    await q.query(`
      CREATE TABLE crowd_directory (
        counterparty_key text NOT NULL,
        type text NOT NULL,
        canonical_id text NOT NULL,
        votes integer NOT NULL,
        ${ts},
        CONSTRAINT pk_crowd_directory PRIMARY KEY (counterparty_key, type, canonical_id),
        CONSTRAINT ck_crowd_directory_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_crowd_directory_votes CHECK (votes > 0)
      )`);
    await q.query(`
      CREATE TABLE ai_category_cache (
        counterparty_key text NOT NULL,
        type text NOT NULL,
        canonical_id text NULL,
        confidence numeric(4,3) NULL,
        model text NOT NULL,
        ${ts},
        CONSTRAINT pk_ai_category_cache PRIMARY KEY (counterparty_key, type),
        CONSTRAINT ck_ai_category_cache_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_ai_category_cache_confidence CHECK (confidence IS NULL OR (confidence >= 0 AND confidence <= 1))
      )`);
    await q.query(`CREATE INDEX ix_ai_category_cache_created ON ai_category_cache (created_at)`);

    await q.query(`
      CREATE TABLE friend_requests (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        from_user_id uuid NOT NULL,
        to_user_id uuid NOT NULL,
        status text NOT NULL DEFAULT 'pending',
        decided_at timestamptz NULL,
        ${ts},
        CONSTRAINT fk_friend_requests_from ${userFk('from_user_id')},
        CONSTRAINT fk_friend_requests_to ${userFk('to_user_id')},
        CONSTRAINT ck_friend_requests_status CHECK (status IN ('pending', 'accepted', 'declined', 'cancelled', 'expired')),
        CONSTRAINT ck_friend_requests_not_self CHECK (from_user_id <> to_user_id)
      )`);
    await q.query(`CREATE UNIQUE INDEX uq_friend_requests_pending_pair ON friend_requests
      (LEAST(from_user_id, to_user_id), GREATEST(from_user_id, to_user_id)) WHERE status = 'pending'`);
    await q.query(`CREATE INDEX ix_friend_requests_to ON friend_requests (to_user_id, status)`);
    await q.query(`CREATE INDEX ix_friend_requests_from ON friend_requests (from_user_id, status)`);

    await q.query(`
      CREATE TABLE friendships (
        user_a_id uuid NOT NULL,
        user_b_id uuid NOT NULL,
        ${ts},
        CONSTRAINT pk_friendships PRIMARY KEY (user_a_id, user_b_id),
        CONSTRAINT fk_friendships_a ${userFk('user_a_id')},
        CONSTRAINT fk_friendships_b ${userFk('user_b_id')},
        CONSTRAINT ck_friendships_order CHECK (user_a_id < user_b_id)
      )`);
    await q.query(`CREATE INDEX ix_friendships_user_b ON friendships (user_b_id)`);

    await q.query(`
      CREATE TABLE blocks (
        blocker_id uuid NOT NULL,
        blocked_id uuid NOT NULL,
        ${ts},
        CONSTRAINT pk_blocks PRIMARY KEY (blocker_id, blocked_id),
        CONSTRAINT fk_blocks_blocker ${userFk('blocker_id')},
        CONSTRAINT fk_blocks_blocked ${userFk('blocked_id')},
        CONSTRAINT ck_blocks_not_self CHECK (blocker_id <> blocked_id)
      )`);
    await q.query(`CREATE INDEX ix_blocks_blocked ON blocks (blocked_id)`);

    await q.query(`
      CREATE TABLE groups (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        name text NOT NULL,
        owner_id uuid NOT NULL,
        code text NOT NULL,
        code_created_at timestamptz NOT NULL DEFAULT now(),
        ${ts},
        CONSTRAINT uq_groups_code UNIQUE (code),
        CONSTRAINT fk_groups_owner FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE RESTRICT,
        CONSTRAINT ck_groups_name CHECK (char_length(name) BETWEEN 1 AND 40),
        CONSTRAINT ck_groups_code CHECK (code ~ '^GRP-[A-HJ-NP-Z2-9]{4}$')
      )`);
    await q.query(`CREATE INDEX ix_groups_owner ON groups (owner_id)`);

    await q.query(`
      CREATE TABLE group_members (
        group_id uuid NOT NULL,
        user_id uuid NOT NULL,
        joined_at timestamptz NOT NULL DEFAULT now(),
        ${ts},
        CONSTRAINT pk_group_members PRIMARY KEY (group_id, user_id),
        CONSTRAINT fk_group_members_group FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
        CONSTRAINT fk_group_members_user ${userFk()}
      )`);
    await q.query(`CREATE INDEX ix_group_members_user ON group_members (user_id)`);

    await q.query(`
      CREATE TABLE join_requests (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        group_id uuid NOT NULL,
        user_id uuid NOT NULL,
        status text NOT NULL DEFAULT 'pending',
        expires_at timestamptz NOT NULL,
        decided_at timestamptz NULL,
        ${ts},
        CONSTRAINT fk_join_requests_group FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
        CONSTRAINT fk_join_requests_user ${userFk()},
        CONSTRAINT ck_join_requests_status CHECK (status IN ('pending', 'approved', 'declined', 'cancelled', 'expired'))
      )`);
    await q.query(
      `CREATE UNIQUE INDEX uq_join_requests_pending ON join_requests (group_id, user_id) WHERE status = 'pending'`,
    );
    await q.query(`CREATE INDEX ix_join_requests_group ON join_requests (group_id, status)`);
    await q.query(`CREATE INDEX ix_join_requests_user ON join_requests (user_id, status)`);

    await q.query(`
      CREATE TABLE removed_notices (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL,
        group_name text NOT NULL,
        ${ts},
        CONSTRAINT fk_removed_notices_user ${userFk()}
      )`);
    await q.query(`CREATE INDEX ix_removed_notices_user ON removed_notices (user_id)`);

    await q.query(`
      CREATE TABLE posts (
        id uuid PRIMARY KEY,
        author_id uuid NOT NULL,
        payment_id uuid NULL,
        amount numeric(14,2) NOT NULL,
        currency text NOT NULL DEFAULT 'MYR',
        type text NOT NULL,
        counterparty_name text NOT NULL,
        category_name text NULL,
        category_canonical_id text NULL,
        color_hex text NULL,
        paid_on date NOT NULL,
        caption text NULL,
        photo_key text NULL,
        deleted_at timestamptz NULL,
        ${ts},
        CONSTRAINT fk_posts_author ${userFk('author_id')},
        CONSTRAINT fk_posts_payment FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE SET NULL,
        CONSTRAINT ck_posts_amount CHECK (amount > 0),
        CONSTRAINT ck_posts_currency CHECK (currency = 'MYR'),
        CONSTRAINT ck_posts_type CHECK (type IN ('spent', 'received')),
        CONSTRAINT ck_posts_caption CHECK (caption IS NULL OR char_length(caption) <= 280)
      )`);
    await q.query(`CREATE INDEX ix_posts_author_created ON posts (author_id, created_at DESC)`);
    await q.query(
      `CREATE INDEX ix_posts_created ON posts (created_at DESC, id DESC) WHERE deleted_at IS NULL`,
    );

    await q.query(`
      CREATE TABLE post_audiences (
        id bigserial PRIMARY KEY,
        post_id uuid NOT NULL,
        audience text NOT NULL,
        group_id uuid NULL,
        ${ts},
        CONSTRAINT fk_post_audiences_post FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
        CONSTRAINT fk_post_audiences_group FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
        CONSTRAINT ck_post_audiences_kind CHECK (
          (audience = 'friends' AND group_id IS NULL) OR (audience = 'group' AND group_id IS NOT NULL))
      )`);
    await q.query(
      `CREATE UNIQUE INDEX uq_post_audiences_friends ON post_audiences (post_id) WHERE audience = 'friends'`,
    );
    await q.query(
      `CREATE UNIQUE INDEX uq_post_audiences_group ON post_audiences (post_id, group_id) WHERE audience = 'group'`,
    );
    await q.query(`CREATE INDEX ix_post_audiences_group ON post_audiences (group_id)`);

    await q.query(`
      CREATE TABLE reactions (
        post_id uuid NOT NULL,
        user_id uuid NOT NULL,
        kind text NOT NULL,
        ${ts},
        CONSTRAINT pk_reactions PRIMARY KEY (post_id, user_id),
        CONSTRAINT fk_reactions_post FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
        CONSTRAINT fk_reactions_user ${userFk()},
        CONSTRAINT ck_reactions_kind CHECK (kind IN ('like', 'wow', 'same', 'ouch', 'smart'))
      )`);
    await q.query(`CREATE INDEX ix_reactions_user ON reactions (user_id)`);

    await q.query(`
      CREATE TABLE insights (
        user_id uuid NOT NULL,
        month text NOT NULL,
        facts jsonb NOT NULL,
        summary text NOT NULL,
        summary_source text NOT NULL,
        model text NULL,
        ${ts},
        CONSTRAINT pk_insights PRIMARY KEY (user_id, month),
        CONSTRAINT fk_insights_user ${userFk()},
        CONSTRAINT ck_insights_month CHECK (month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
        CONSTRAINT ck_insights_source CHECK (summary_source IN ('ai', 'template'))
      )`);

    await q.query(`
      CREATE TABLE notification_settings (
        user_id uuid NOT NULL,
        event text NOT NULL,
        enabled boolean NOT NULL,
        ${ts},
        CONSTRAINT pk_notification_settings PRIMARY KEY (user_id, event),
        CONSTRAINT fk_notification_settings_user ${userFk()},
        CONSTRAINT ck_notification_settings_event CHECK (event IN (
          'friend_request_received', 'friend_request_accepted', 'join_request', 'join_approved',
          'new_post', 'reaction', 'insight_ready'))
      )`);
  }

  async down(q: QueryRunner): Promise<void> {
    for (const table of [
      'notification_settings',
      'insights',
      'reactions',
      'post_audiences',
      'posts',
      'removed_notices',
      'join_requests',
      'group_members',
      'groups',
      'blocks',
      'friendships',
      'friend_requests',
      'ai_category_cache',
      'crowd_directory',
      'crowd_votes',
      'sync_watermarks',
      'counterparty_overrides',
      'my_accounts',
      'plan_targets',
      'categories',
      'payments',
      'devices',
      'users',
    ]) {
      await q.query(`DROP TABLE IF EXISTS ${table}`);
    }
    await q.query(`DROP SEQUENCE IF EXISTS sync_change_seq`);
  }
}
