import { Logger } from '@nestjs/common';
import {
  DeleteObjectCommand,
  DeleteObjectsCommand,
  DeleteObjectTaggingCommand,
  GetObjectCommand,
  HeadObjectCommand,
  ListObjectsV2Command,
  S3Client,
} from '@aws-sdk/client-s3';
import { createPresignedPost } from '@aws-sdk/s3-presigned-post';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { randomUUID } from 'node:crypto';

export interface PresignPostInput {
  key: string;
  /** Exact Content-Type the upload must carry (TR-MED-01). */
  contentType: string;
  minBytes: number;
  maxBytes: number;
  expiresInSec: number;
  /** Object tags set at upload, e.g. {orphan: "true"} (TR-MED-02). */
  tags: Record<string, string>;
}

export interface PresignedUpload {
  /** Form action the phone POSTs multipart/form-data to (public endpoint, TR-NET-04). */
  url: string;
  /** Form fields to send before the file, unchanged. */
  fields: Record<string, string>;
  expiresAt: Date;
}

export interface ObjectHead {
  size: number;
  contentType: string | null;
}

/**
 * Object storage behind an interface: S3 (LocalStack locally) or in memory when S3_BUCKET is
 * unset. Pre-signed POST for uploads, HeadObject checks, pre-signed GET for viewing, deletes.
 */
export abstract class ObjectStorage {
  abstract createPresignedPost(input: PresignPostInput): Promise<PresignedUpload>;
  /** HeadObject: null when the object does not exist. */
  abstract head(key: string): Promise<ObjectHead | null>;
  abstract presignGet(key: string, expiresInSec: number): Promise<string>;
  /** Idempotent. */
  abstract deleteObject(key: string): Promise<void>;
  /** Drops every tag (the post now uses the photo, so the orphan rule no longer applies). */
  abstract removeTags(key: string): Promise<void>;
  /** Deletes every object under a prefix. Returns how many were deleted. */
  abstract deletePrefix(prefix: string): Promise<number>;
}

/** S3 POST `tagging` field: an XML TagSet. */
export function taggingXml(tags: Record<string, string>): string {
  const esc = (s: string) =>
    s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const body = Object.entries(tags)
    .map(([k, v]) => `<Tag><Key>${esc(k)}</Key><Value>${esc(v)}</Value></Tag>`)
    .join('');
  return `<Tagging><TagSet>${body}</TagSet></Tagging>`;
}

export class S3ObjectStorage extends ObjectStorage {
  /**
   * @param client internal endpoint (S3_ENDPOINT) for server-side calls
   * @param publicClient endpoint signed into URLs given to the phone (S3_PUBLIC_ENDPOINT)
   */
  constructor(
    private readonly client: S3Client,
    private readonly bucket: string,
    private readonly publicClient: S3Client = client,
  ) {
    super();
  }

  async createPresignedPost(input: PresignPostInput): Promise<PresignedUpload> {
    const tagging = taggingXml(input.tags);
    const expiresAt = new Date(Date.now() + input.expiresInSec * 1000);
    const post = await createPresignedPost(this.publicClient, {
      Bucket: this.bucket,
      Key: input.key,
      Conditions: [
        ['content-length-range', input.minBytes, input.maxBytes],
        ['eq', '$Content-Type', input.contentType],
        ['eq', '$tagging', tagging],
      ],
      Fields: { 'Content-Type': input.contentType, tagging },
      Expires: input.expiresInSec,
    });
    return { url: post.url, fields: post.fields, expiresAt };
  }

  async head(key: string): Promise<ObjectHead | null> {
    try {
      const r = await this.client.send(new HeadObjectCommand({ Bucket: this.bucket, Key: key }));
      return { size: r.ContentLength ?? 0, contentType: r.ContentType ?? null };
    } catch (err) {
      if (isNotFound(err)) return null;
      throw err;
    }
  }

  presignGet(key: string, expiresInSec: number): Promise<string> {
    return getSignedUrl(
      this.publicClient,
      new GetObjectCommand({ Bucket: this.bucket, Key: key }),
      {
        expiresIn: expiresInSec,
      },
    );
  }

  async deleteObject(key: string): Promise<void> {
    await this.client.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: key }));
  }

  async removeTags(key: string): Promise<void> {
    await this.client.send(new DeleteObjectTaggingCommand({ Bucket: this.bucket, Key: key }));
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

function isNotFound(err: unknown): boolean {
  if (!err || typeof err !== 'object') return false;
  const e = err as { name?: string; $metadata?: { httpStatusCode?: number } };
  return e.name === 'NotFound' || e.name === 'NoSuchKey' || e.$metadata?.httpStatusCode === 404;
}

/** An S3-style refusal from the in-memory fake (the code S3 would answer with). */
export class StorageRefusal extends Error {
  constructor(
    readonly code: 'AccessDenied' | 'EntityTooLarge' | 'EntityTooSmall' | 'InvalidPolicy',
    message: string,
  ) {
    super(message);
  }
}

interface StoredMeta {
  size: number;
  contentType: string | null;
  tags: Record<string, string>;
}

interface PendingPost extends PresignPostInput {
  expiresAt: Date;
}

/**
 * In-memory stand-in outside production when S3_ENDPOINT is unset (tests, bare host runs). `simulateUpload` applies
 * the same policy checks S3 applies to a pre-signed POST (expiry, size range, exact content
 * type), so refusals (TC-PST-07/08) are testable without LocalStack.
 */
export class InMemoryObjectStorage extends ObjectStorage {
  private readonly logger = new Logger('InMemoryObjectStorage');
  readonly objects = new Set<string>();
  private readonly meta = new Map<string, StoredMeta>();
  private readonly pending = new Map<string, PendingPost>();

  async createPresignedPost(input: PresignPostInput): Promise<PresignedUpload> {
    const id = randomUUID();
    const expiresAt = new Date(Date.now() + input.expiresInSec * 1000);
    this.pending.set(id, { ...input, expiresAt });
    const policy = {
      expiration: expiresAt.toISOString(),
      conditions: [
        ['content-length-range', input.minBytes, input.maxBytes],
        ['eq', '$Content-Type', input.contentType],
        { key: input.key },
      ],
    };
    return {
      url: 'memory://media/',
      fields: {
        key: input.key,
        'Content-Type': input.contentType,
        tagging: taggingXml(input.tags),
        Policy: Buffer.from(JSON.stringify(policy)).toString('base64'),
        'X-Memory-Upload': id,
      },
      expiresAt,
    };
  }

  /** The phone's multipart POST, checked like S3 checks a POST policy. */
  simulateUpload(
    fields: Record<string, string>,
    file: { size: number; contentType: string },
    now: Date = new Date(),
  ): string {
    const p = this.pending.get(fields['X-Memory-Upload'] ?? '');
    if (!p || p.key !== fields.key) throw new StorageRefusal('InvalidPolicy', 'Unknown policy');
    if (now.getTime() >= p.expiresAt.getTime()) {
      throw new StorageRefusal('AccessDenied', 'Invalid according to Policy: Policy expired.');
    }
    if (file.size > p.maxBytes) throw new StorageRefusal('EntityTooLarge', 'Too large');
    if (file.size < p.minBytes) throw new StorageRefusal('EntityTooSmall', 'Too small');
    if (file.contentType !== p.contentType || fields['Content-Type'] !== p.contentType) {
      throw new StorageRefusal('AccessDenied', 'Invalid according to Policy: Content-Type');
    }
    this.putObject(p.key, { size: file.size, contentType: file.contentType, tags: p.tags });
    return p.key;
  }

  /** Test helper: an object as if uploaded some other way. */
  putObject(key: string, meta: Partial<StoredMeta> = {}): void {
    this.objects.add(key);
    this.meta.set(key, {
      size: meta.size ?? 1,
      contentType: meta.contentType ?? null,
      tags: meta.tags ?? {},
    });
  }

  tagsOf(key: string): Record<string, string> | null {
    return this.objects.has(key) ? { ...(this.meta.get(key)?.tags ?? {}) } : null;
  }

  async head(key: string): Promise<ObjectHead | null> {
    if (!this.objects.has(key)) return null;
    const m = this.meta.get(key);
    return { size: m?.size ?? 1, contentType: m?.contentType ?? null };
  }

  async presignGet(key: string, expiresInSec: number): Promise<string> {
    const expires = Math.floor(Date.now() / 1000) + expiresInSec;
    return `memory://media/${key}?X-Amz-Expires=${expiresInSec}&expires=${expires}`;
  }

  async deleteObject(key: string): Promise<void> {
    this.objects.delete(key);
    this.meta.delete(key);
  }

  async removeTags(key: string): Promise<void> {
    const m = this.meta.get(key);
    if (m) m.tags = {};
  }

  async deletePrefix(prefix: string): Promise<number> {
    let n = 0;
    for (const key of [...this.objects]) {
      if (key.startsWith(prefix)) {
        this.objects.delete(key);
        this.meta.delete(key);
        n++;
      }
    }
    this.logger.debug(`Deleted ${n} objects under ${prefix}`);
    return n;
  }
}
