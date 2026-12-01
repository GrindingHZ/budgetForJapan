import { HeadBucketCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import type { Photo } from '../generate/model.js';

export interface S3Settings {
  bucket: string;
  region: string;
  endpoint: string | undefined;
  forcePathStyle: boolean;
}

export function s3SettingsFromEnv(env: NodeJS.ProcessEnv): S3Settings | null {
  const bucket = env['S3_BUCKET'];
  if (!bucket) return null;
  return {
    bucket,
    region: env['AWS_REGION'] ?? 'ap-southeast-5',
    endpoint: env['S3_ENDPOINT'] || undefined,
    forcePathStyle: env['S3_FORCE_PATH_STYLE'] === 'true',
  };
}

/**
 * Uploads the placeholder post photos (TR-MED-01 keys posts/{userId}/{uuid}.jpg). Returns false
 * when the bucket cannot be reached, so the caller seeds posts without photos.
 */
export async function uploadPhotos(
  settings: S3Settings,
  photos: readonly Photo[],
  log: (m: string) => void,
): Promise<boolean> {
  const client = new S3Client({
    region: settings.region,
    endpoint: settings.endpoint,
    forcePathStyle: settings.forcePathStyle,
    maxAttempts: 1,
    requestHandler: { connectionTimeout: 2000, requestTimeout: 10000 },
  });
  try {
    await client.send(new HeadBucketCommand({ Bucket: settings.bucket }));
  } catch (err) {
    log(
      `WARN: S3 bucket ${settings.bucket} at ${settings.endpoint ?? 'AWS'} is not reachable (${(err as Error).name}); posts are seeded without photos.`,
    );
    client.destroy();
    return false;
  }
  try {
    for (const p of photos) {
      await client.send(
        new PutObjectCommand({
          Bucket: settings.bucket,
          Key: p.key,
          Body: p.bytes,
          ContentType: 'image/jpeg',
          ContentLength: p.bytes.length,
        }),
      );
    }
    return true;
  } catch (err) {
    log(`WARN: photo upload failed (${(err as Error).message}); posts are seeded without photos.`);
    return false;
  } finally {
    client.destroy();
  }
}
