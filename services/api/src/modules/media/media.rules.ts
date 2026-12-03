/** Post photo rules (BR-PST-03, TR-MED-01/02, Appendix A). Pure: no Nest, no AWS. */

/** 5 MB (BR-PST-03), checked on the request and with HeadObject when the post is created. */
export const POST_PHOTO_MAX_BYTES = 5 * 1024 * 1024;
export const POST_PHOTO_MIN_BYTES = 1;

/** Upload URL 15 min, view URL 60 min (TR-MED-01, TR-FED-02). */
export const UPLOAD_URL_SECONDS = 15 * 60;
export const VIEW_URL_SECONDS = 60 * 60;

export const POST_PHOTO_PREFIX = 'posts/';

/** Profile photos: same types and size limit as post photos, under their own prefix. */
export const AVATAR_PREFIX = 'avatars/';

/** cleanup-daily deletes an upload that no post uses after this long. */
export const ORPHAN_PHOTO_HOURS = 24;

export const POST_PHOTO_TYPES = { 'image/jpeg': 'jpg', 'image/png': 'png' } as const;
export type PostPhotoType = keyof typeof POST_PHOTO_TYPES;
export const POST_PHOTO_CONTENT_TYPES = Object.keys(POST_PHOTO_TYPES) as PostPhotoType[];

const UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
const KEY_PATTERN = new RegExp(`^posts/(${UUID})/(${UUID})\\.(jpg|png)$`);
const AVATAR_KEY_PATTERN = new RegExp(`^avatars/(${UUID})/(${UUID})\\.(jpg|png)$`);

export function isPostPhotoType(value: string): value is PostPhotoType {
  return Object.prototype.hasOwnProperty.call(POST_PHOTO_TYPES, value);
}

/** posts/{userId}/{uuid}.{jpg|png} (TR-MED-01). */
export function postPhotoKey(userId: string, id: string, contentType: PostPhotoType): string {
  return `${POST_PHOTO_PREFIX}${userId.toLowerCase()}/${id.toLowerCase()}.${POST_PHOTO_TYPES[contentType]}`;
}

/** avatars/{userId}/{uuid}.{jpg|png}: a new key per upload, so a cached old photo never shows. */
export function avatarKey(userId: string, id: string, contentType: PostPhotoType): string {
  return `${AVATAR_PREFIX}${userId.toLowerCase()}/${id.toLowerCase()}.${POST_PHOTO_TYPES[contentType]}`;
}

export type UploadProblem = 'type' | 'too_large' | 'too_small';

/** Checks the upload request before anything is signed. */
export function uploadProblem(contentType: string, sizeBytes: number): UploadProblem | null {
  if (!isPostPhotoType(contentType)) return 'type';
  if (!Number.isInteger(sizeBytes) || sizeBytes < POST_PHOTO_MIN_BYTES) return 'too_small';
  if (sizeBytes > POST_PHOTO_MAX_BYTES) return 'too_large';
  return null;
}

export type PhotoKeyProblem = 'format' | 'not_yours';

/** A photoKey sent with a post must be a post photo key under the caller's prefix. */
export function photoKeyProblem(userId: string, key: string): PhotoKeyProblem | null {
  return keyProblem(KEY_PATTERN, userId, key);
}

/** A photoKey sent to PUT /v1/me/avatar must be an avatar key under the caller's prefix. */
export function avatarKeyProblem(userId: string, key: string): PhotoKeyProblem | null {
  return keyProblem(AVATAR_KEY_PATTERN, userId, key);
}

function keyProblem(pattern: RegExp, userId: string, key: string): PhotoKeyProblem | null {
  const m = pattern.exec(key);
  if (!m) return 'format';
  return m[1] === userId.toLowerCase() ? null : 'not_yours';
}

export type StoredPhotoProblem = 'missing' | 'too_large' | 'too_small' | 'type';

/** HeadObject result check: exists, allowed size, a type matching the key's extension. */
export function storedPhotoProblem(
  key: string,
  head: { size: number; contentType: string | null } | null,
): StoredPhotoProblem | null {
  if (!head) return 'missing';
  if (head.size > POST_PHOTO_MAX_BYTES) return 'too_large';
  if (head.size < POST_PHOTO_MIN_BYTES) return 'too_small';
  const ct = head.contentType ?? '';
  if (!isPostPhotoType(ct) || !key.endsWith(`.${POST_PHOTO_TYPES[ct]}`)) return 'type';
  return null;
}

/** Keys of the objects last written before `cutoff`. */
export function keysWrittenBefore(
  objects: readonly { key: string; lastModified: Date }[],
  cutoff: Date,
): string[] {
  return objects.filter((o) => o.lastModified.getTime() < cutoff.getTime()).map((o) => o.key);
}
