import { MigrationInterface, QueryRunner } from 'typeorm';

/**
 * Profile photos: the storage key of the user's current avatar (avatars/{userId}/{uuid}.jpg),
 * null when none. The object is deleted when replaced, removed or the account goes.
 */
export class UserAvatars1764979200000 implements MigrationInterface {
  name = 'UserAvatars1764979200000';

  async up(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_key text NULL`);
  }

  async down(q: QueryRunner): Promise<void> {
    await q.query(`ALTER TABLE users DROP COLUMN IF EXISTS avatar_key`);
  }
}
