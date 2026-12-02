import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Push via FCM is replaced by a per-user inbox the app reads after each sync (ADR 0021):
 * adds user_notifications and drops devices, which only held FCM tokens.
 */
export class NotificationInbox1764720000000 implements MigrationInterface {
  name = 'NotificationInbox1764720000000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE user_notifications (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id uuid NOT NULL,
        type text NOT NULL,
        title text NOT NULL,
        body text NOT NULL,
        target_type text NULL,
        target_id text NULL,
        created_at timestamptz NOT NULL DEFAULT now(),
        CONSTRAINT fk_user_notifications_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        CONSTRAINT ck_user_notifications_type CHECK (type IN ('friend_request_received',
          'friend_request_accepted', 'join_request', 'join_approved', 'new_post', 'reaction',
          'insight_ready')),
        CONSTRAINT ck_user_notifications_target_type CHECK (target_type IS NULL OR target_type IN
          ('post', 'group', 'friends', 'insight'))
      )`);
    await q.query(
      `CREATE INDEX ix_user_notifications_user_created ON user_notifications (user_id, created_at, id)`,
    );
    await q.query(`ALTER TABLE user_notifications ENABLE ROW LEVEL SECURITY`);
    await q.query(`DROP TABLE devices`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`
      CREATE TABLE devices (
        id text PRIMARY KEY,
        user_id uuid NOT NULL,
        fcm_token text NULL,
        app_version text NULL,
        last_seen_at timestamptz NOT NULL DEFAULT now(),
        created_at timestamptz NOT NULL DEFAULT now(),
        updated_at timestamptz NOT NULL DEFAULT now(),
        CONSTRAINT uq_devices_fcm_token UNIQUE (fcm_token),
        CONSTRAINT fk_devices_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )`);
    await q.query(`CREATE INDEX ix_devices_user_id ON devices (user_id)`);
    await q.query(`ALTER TABLE devices ENABLE ROW LEVEL SECURITY`);
    await q.query(`DROP TABLE user_notifications`);
  }
}
