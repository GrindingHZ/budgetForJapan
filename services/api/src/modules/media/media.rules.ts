/** Post photo rules (BR-PST-03, TR-MED-01/02, Appendix A). Pure: no Nest, no AWS. */

/** 5 MB (BR-PST-03): the pre-signed POST allows 1..5242880 bytes. */
export const POST_PHOTO_MAX_BYTES = 5 * 1024 * 1024;
export const POST_PHOTO_MIN_BYTES = 1;

/** Upload URL 15 min, view URL 60 min (TR-MED-01, TR-FED-02). */
export const UPLOAD_URL_SECONDS = 15 * 60;
export const VIEW_URL_SECONDS = 60 * 60;

/** Tag set at upload; the lifecycle rule deletes tagged objects after 24 h (TR-MED-02). */
export const ORPHAN_TAGS: Readonly<Record<string, string>> = { orphan: 'true' };

export const POST_PHOTO_TYPES = { 'image/jpeg': 'jpg', 'image/png': 'png' } as const;
export type PostPhotoType = keyof typeof POST_PHOTO_TYPES;
export const POST_PHOTO_CONTENT_TYPES = Object.keys(POST_PHOTO_TYPES) as PostPhotoType[];

const UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
const KEY_PATTERN = new RegExp(`^posts/(${UUID})/(${UUID})\\.(jpg|png)$`);

export function isPostPhotoType(value: string): value is PostPhotoType {
  return Object.prototype.hasOwnProperty.call(POST_PHOTO_TYPES, value);
}

/** posts/{userId}/{uuid}.{jpg|png} (TR-MED-01). */
export function postPhotoKey(userId: string, id: string, contentType: PostPhotoType): string {
  return `posts/${userId.toLowerCase()}/${id.toLowerCase()}.${POST_PHOTO_TYPES[contentType]}`;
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
  const m = KEY_PATTERN.exec(key);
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
