import { Logger } from '@nestjs/common';
import { DeleteObjectsCommand, ListObjectsV2Command, S3Client } from '@aws-sdk/client-s3';

/**
 * Object storage behind an interface. The media module (P5) adds pre-signed upload/download;
 * account deletion (BR-ACC-08) uses deletePrefix.
 */
export abstract class ObjectStorage {
  /** Deletes every object under a prefix. Returns how many were deleted. */
  abstract deletePrefix(prefix: string): Promise<number>;
}

export class S3ObjectStorage extends ObjectStorage {
  constructor(
    private readonly client: S3Client,
    private readonly bucket: string,
  ) {
    super();
  }

  async deletePrefix(prefix: string): Promise<number> {
    let deleted = 0;
    let token: string | undefined;
    do {
      const page = await this.client.send(
        new ListObjectsV2Command({ Bucket: this.bucket, Prefix: prefix, ContinuationToken: token }),
      );
      const keys = (page.Contents ?? []).flatMap((o) => (o.Key ? [{ Key: o.Key }] : []));
      if (keys.length > 0) {
        await this.client.send(
          new DeleteObjectsCommand({ Bucket: this.bucket, Delete: { Objects: keys, Quiet: true } }),
        );
        deleted += keys.length;
      }
      token = page.IsTruncated ? page.NextContinuationToken : undefined;
    } while (token);
    return deleted;
  }
}

/** In-memory stand-in when S3_BUCKET is unset (unit and e2e tests). */
export class InMemoryObjectStorage extends ObjectStorage {
  private readonly logger = new Logger('InMemoryObjectStorage');
  readonly objects = new Set<string>();

  async deletePrefix(prefix: string): Promise<number> {
    let n = 0;
    for (const key of [...this.objects]) {
      if (key.startsWith(prefix)) {
        this.objects.delete(key);
        n++;
      }
    }
    this.logger.debug(`Deleted ${n} objects under ${prefix}`);
    return n;
  }
}
