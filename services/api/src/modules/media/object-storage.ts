import {
  DeleteObjectCommand,
  DeleteObjectsCommand,
  GetObjectCommand,
  HeadObjectCommand,
  ListObjectsV2Command,
  PutObjectCommand,
  S3Client,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { randomUUID } from 'node:crypto';

export interface PresignPutInput {
  key: string;
  /** Signed into the URL: the PUT must carry exactly this Content-Type (TR-MED-01). */
  contentType: string;
  expiresInSec: number;
}

export interface PresignedPut {
  /** Signed for the public endpoint (TR-NET-04). */
  url: string;
  headers: { 'Content-Type': string };
  expiresAt: Date;
}

export interface ObjectHead {
  size: number;
  contentType: string | null;
}

export interface StoredObject {
  key: string;
  lastModified: Date;
}

/**
 * Object storage behind an interface: S3-compatible (Supabase Storage, LocalStack locally) or in
 * memory. Pre-signed PUT for uploads, HeadObject checks, pre-signed GET for viewing, deletes.
 */
export abstract class ObjectStorage {
  abstract presignPut(input: PresignPutInput): Promise<PresignedPut>;
  /** HeadObject: null when the object does not exist. */
  abstract head(key: string): Promise<ObjectHead | null>;
  abstract presignGet(key: string, expiresInSec: number): Promise<string>;
  /** Idempotent. */
  abstract deleteObject(key: string): Promise<void>;
  /** At most 1000 keys (one S3 DeleteObjects call). */
  abstract deleteObjects(keys: string[]): Promise<void>;
  /** Objects under a prefix, one page (≤ 1000) at a time. */
  abstract listPages(prefix: string): AsyncIterable<StoredObject[]>;

  /** Deletes every object under a prefix. Returns how many were deleted. */
  async deletePrefix(prefix: string): Promise<number> {
    let deleted = 0;
    for await (const page of this.listPages(prefix)) {
      if (page.length === 0) continue;
      await this.deleteObjects(page.map((o) => o.key));
      deleted += page.length;
    }
    return deleted;
  }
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

  async presignPut(input: PresignPutInput): Promise<PresignedPut> {
    const expiresAt = new Date(Date.now() + input.expiresInSec * 1000);
    const url = await getSignedUrl(
      this.publicClient,
      new PutObjectCommand({ Bucket: this.bucket, Key: input.key, ContentType: input.contentType }),
      { expiresIn: input.expiresInSec, signableHeaders: new Set(['content-type']) },
    );
    return { url, headers: { 'Content-Type': input.contentType }, expiresAt };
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
      { expiresIn: expiresInSec },
    );
  }

  async deleteObject(key: string): Promise<void> {
    await this.client.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: key }));
  }

  async deleteObjects(keys: string[]): Promise<void> {
    if (keys.length === 0) return;
    await this.client.send(
      new DeleteObjectsCommand({
        Bucket: this.bucket,
        Delete: { Objects: keys.map((Key) => ({ Key })), Quiet: true },
      }),
    );
  }

  async *listPages(prefix: string): AsyncIterable<StoredObject[]> {
    let token: string | undefined;
    do {
      const page = await this.client.send(
        new ListObjectsV2Command({ Bucket: this.bucket, Prefix: prefix, ContinuationToken: token }),
      );
      yield (page.Contents ?? []).flatMap((o) =>
        o.Key ? [{ key: o.Key, lastModified: o.LastModified ?? new Date() }] : [],
      );
      token = page.IsTruncated ? page.NextContinuationToken : undefined;
    } while (token);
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
    readonly code: 'AccessDenied' | 'SignatureDoesNotMatch',
    message: string,
  ) {
    super(message);
  }
}

interface StoredMeta {
  size: number;
  contentType: string | null;
  lastModified: Date;
}

interface PendingPut extends PresignPutInput {
  expiresAt: Date;
}

const MEMORY_URL = 'memory://media/';

/**
 * In-memory stand-in outside production when S3_ENDPOINT is unset (tests, bare host runs).
 * `simulatePut` refuses what S3 refuses for a pre-signed PUT (expired URL, a Content-Type other
 * than the signed one); S3 does not limit the size, so neither does the fake.
 */
export class InMemoryObjectStorage extends ObjectStorage {
  readonly objects = new Set<string>();
  private readonly meta = new Map<string, StoredMeta>();
  private readonly pending = new Map<string, PendingPut>();

  async presignPut(input: PresignPutInput): Promise<PresignedPut> {
    const id = randomUUID();
    const expiresAt = new Date(Date.now() + input.expiresInSec * 1000);
    this.pending.set(id, { ...input, expiresAt });
    return {
      url: `${MEMORY_URL}${input.key}?X-Amz-Expires=${input.expiresInSec}&X-Memory-Upload=${id}`,
      headers: { 'Content-Type': input.contentType },
      expiresAt,
    };
  }

  /** The phone's PUT of the file to a pre-signed URL. Returns the stored key. */
  simulatePut(
    url: string,
    file: { size: number; contentType: string },
    now: Date = new Date(),
  ): string {
    const parsed = new URL(url);
    const p = this.pending.get(parsed.searchParams.get('X-Memory-Upload') ?? '');
    if (!p || `${MEMORY_URL}${p.key}` !== `${parsed.protocol}//${parsed.host}${parsed.pathname}`) {
      throw new StorageRefusal('SignatureDoesNotMatch', 'Unknown signature');
    }
    if (now.getTime() >= p.expiresAt.getTime()) {
      throw new StorageRefusal('AccessDenied', 'Request has expired');
    }
    if (file.contentType !== p.contentType) {
      throw new StorageRefusal('SignatureDoesNotMatch', 'Content-Type differs from the signed one');
    }
    this.putObject(p.key, { size: file.size, contentType: file.contentType, lastModified: now });
    return p.key;
  }

  /** Test helper: an object as if uploaded some other way. */
  putObject(key: string, meta: Partial<StoredMeta> = {}): void {
    this.objects.add(key);
    this.meta.set(key, {
      size: meta.size ?? 1,
      contentType: meta.contentType ?? null,
      lastModified: meta.lastModified ?? new Date(),
    });
  }

  async head(key: string): Promise<ObjectHead | null> {
    if (!this.objects.has(key)) return null;
    const m = this.meta.get(key);
    return { size: m?.size ?? 1, contentType: m?.contentType ?? null };
  }

  async presignGet(key: string, expiresInSec: number): Promise<string> {
    const expires = Math.floor(Date.now() / 1000) + expiresInSec;
    return `${MEMORY_URL}${key}?X-Amz-Expires=${expiresInSec}&expires=${expires}`;
  }

  async deleteObject(key: string): Promise<void> {
    this.objects.delete(key);
    this.meta.delete(key);
  }

  async deleteObjects(keys: string[]): Promise<void> {
    for (const key of keys) await this.deleteObject(key);
  }

  async *listPages(prefix: string): AsyncIterable<StoredObject[]> {
    const all = [...this.objects]
      .filter((key) => key.startsWith(prefix))
      .sort()
      .map((key) => ({ key, lastModified: this.meta.get(key)?.lastModified ?? new Date() }));
    for (let i = 0; i < all.length; i += 1000) yield all.slice(i, i + 1000);
  }
}
