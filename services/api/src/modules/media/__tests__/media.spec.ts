import { S3Client } from '@aws-sdk/client-s3';
import {
  isPostPhotoType,
  photoKeyProblem,
  POST_PHOTO_MAX_BYTES,
  postPhotoKey,
  storedPhotoProblem,
  uploadProblem,
} from '../media.rules';
import { MediaService } from '../media.service';
import {
  InMemoryObjectStorage,
  S3ObjectStorage,
  StorageRefusal,
  taggingXml,
} from '../object-storage';

const USER = '0193f6b2-aaaa-7000-8000-000000000001';
const OTHER = '0193f6b2-bbbb-7000-8000-000000000002';
const ID = '0193f6b2-cccc-7000-8000-000000000003';

describe('media.rules (BR-PST-03, TR-MED-01)', () => {
  it('keys are posts/{userId}/{uuid}.{jpg|png}', () => {
    expect(postPhotoKey(USER, ID, 'image/jpeg')).toBe(`posts/${USER}/${ID}.jpg`);
    expect(postPhotoKey(USER.toUpperCase(), ID, 'image/png')).toBe(`posts/${USER}/${ID}.png`);
    expect(isPostPhotoType('image/gif')).toBe(false);
  });

  it('upload requests: JPEG/PNG, 1..5242880 bytes', () => {
    expect(uploadProblem('image/jpeg', POST_PHOTO_MAX_BYTES)).toBeNull();
    expect(uploadProblem('image/jpeg', POST_PHOTO_MAX_BYTES + 1)).toBe('too_large');
    expect(uploadProblem('image/png', 0)).toBe('too_small');
    expect(uploadProblem('image/png', 1.5)).toBe('too_small');
    expect(uploadProblem('image/webp', 10)).toBe('type');
  });

  it('photoKey must be under the caller’s prefix (TC-PST-07)', () => {
    expect(photoKeyProblem(USER, `posts/${USER}/${ID}.jpg`)).toBeNull();
    expect(photoKeyProblem(USER, `posts/${OTHER}/${ID}.jpg`)).toBe('not_yours');
    expect(photoKeyProblem(USER, `posts/${USER}/../${ID}.jpg`)).toBe('format');
    expect(photoKeyProblem(USER, `posts/${USER}/${ID}.gif`)).toBe('format');
  });

  it('HeadObject result: exists, size, type matching the extension', () => {
    const key = `posts/${USER}/${ID}.jpg`;
    expect(storedPhotoProblem(key, { size: 10, contentType: 'image/jpeg' })).toBeNull();
    expect(storedPhotoProblem(key, null)).toBe('missing');
    expect(
      storedPhotoProblem(key, { size: POST_PHOTO_MAX_BYTES + 1, contentType: 'image/jpeg' }),
    ).toBe('too_large');
    expect(storedPhotoProblem(key, { size: 0, contentType: 'image/jpeg' })).toBe('too_small');
    expect(storedPhotoProblem(key, { size: 10, contentType: 'image/png' })).toBe('type');
    expect(storedPhotoProblem(key, { size: 10, contentType: null })).toBe('type');
  });
});

describe('MediaService', () => {
  const storage = new InMemoryObjectStorage();
  const svc = new MediaService(storage);

  it('signs an upload with the 15-minute policy and orphan tag', async () => {
    const up = await svc.createPostPhotoUpload(USER, { contentType: 'image/png', sizeBytes: 100 });
    expect(up.key).toMatch(new RegExp(`^posts/${USER}/[0-9a-f-]{36}\\.png$`));
    expect(up.maxBytes).toBe(POST_PHOTO_MAX_BYTES);
    expect(up.fields.tagging).toBe(taggingXml({ orphan: 'true' }));
    const policy = JSON.parse(Buffer.from(up.fields.Policy, 'base64').toString());
    expect(policy.conditions).toEqual(
      expect.arrayContaining([['content-length-range', 1, POST_PHOTO_MAX_BYTES]]),
    );
    await expect(
      svc.createPostPhotoUpload(USER, {
        contentType: 'image/png',
        sizeBytes: POST_PHOTO_MAX_BYTES + 1,
      }),
    ).rejects.toMatchObject({ code: 'PAYLOAD_TOO_LARGE' });
    await expect(
      svc.createPostPhotoUpload(USER, { contentType: 'image/gif', sizeBytes: 10 }),
    ).rejects.toMatchObject({ code: 'VALIDATION_FAILED' });
  });

  it('verifies, untags, links and deletes photos', async () => {
    const up = await svc.createPostPhotoUpload(USER, { contentType: 'image/jpeg', sizeBytes: 100 });
    await expect(svc.verifyPostPhoto(USER, up.key)).rejects.toMatchObject({
      details: { reason: 'missing' },
    });
    storage.simulateUpload(up.fields, { size: 100, contentType: 'image/jpeg' });
    await expect(svc.verifyPostPhoto(USER, up.key)).resolves.toBeUndefined();
    await expect(svc.verifyPostPhoto(OTHER, up.key)).rejects.toMatchObject({
      details: { reason: 'not_yours' },
    });
    const big = `posts/${USER}/${ID}.jpg`;
    storage.putObject(big, { size: POST_PHOTO_MAX_BYTES + 1, contentType: 'image/jpeg' });
    await expect(svc.verifyPostPhoto(USER, big)).rejects.toMatchObject({
      code: 'PAYLOAD_TOO_LARGE',
    });
    storage.putObject(big, { size: 10, contentType: 'image/png' });
    await expect(svc.verifyPostPhoto(USER, big)).rejects.toMatchObject({
      details: { reason: 'type' },
    });

    expect(storage.tagsOf(up.key)).toEqual({ orphan: 'true' });
    await svc.markPhotoUsed(up.key);
    expect(storage.tagsOf(up.key)).toEqual({});
    expect(await svc.photoUrl(up.key)).toContain('X-Amz-Expires=3600');
    await svc.deletePhoto(up.key);
    expect(storage.tagsOf(up.key)).toBeNull();
    await expect(storage.head(up.key)).resolves.toBeNull();
  });
});

describe('InMemoryObjectStorage policy checks (TC-PST-07/08)', () => {
  it('refuses expired, oversized, undersized, mistyped and unknown uploads', async () => {
    const s = new InMemoryObjectStorage();
    const post = await s.createPresignedPost({
      key: 'posts/u/a.jpg',
      contentType: 'image/jpeg',
      minBytes: 1,
      maxBytes: 10,
      expiresInSec: 60,
      tags: {},
    });
    const code = (fn: () => unknown) => {
      try {
        fn();
        return 'ok';
      } catch (e) {
        return (e as StorageRefusal).code;
      }
    };
    expect(
      code(() =>
        s.simulateUpload(
          post.fields,
          { size: 5, contentType: 'image/jpeg' },
          new Date(Date.now() + 61_000),
        ),
      ),
    ).toBe('AccessDenied');
    expect(code(() => s.simulateUpload(post.fields, { size: 11, contentType: 'image/jpeg' }))).toBe(
      'EntityTooLarge',
    );
    expect(code(() => s.simulateUpload(post.fields, { size: 0, contentType: 'image/jpeg' }))).toBe(
      'EntityTooSmall',
    );
    expect(code(() => s.simulateUpload(post.fields, { size: 5, contentType: 'image/png' }))).toBe(
      'AccessDenied',
    );
    expect(
      code(() =>
        s.simulateUpload({ ...post.fields, key: 'other' }, { size: 5, contentType: 'image/jpeg' }),
      ),
    ).toBe('InvalidPolicy');
    expect(code(() => s.simulateUpload(post.fields, { size: 5, contentType: 'image/jpeg' }))).toBe(
      'ok',
    );
    s.putObject('posts/u/b.jpg');
    expect(await s.deletePrefix('posts/u/')).toBe(2);
  });
});

describe('S3ObjectStorage (TR-MED-01, TR-NET-04)', () => {
  const make = (endpoint: string) =>
    new S3Client({
      region: 'ap-southeast-5',
      endpoint,
      forcePathStyle: true,
      credentials: { accessKeyId: 'test', secretAccessKey: 'test' },
    });
  const internal = make('http://localstack:4566');
  const pub = make('http://10.0.2.2:4566');
  const s3 = new S3ObjectStorage(internal, 'app-media-local', pub);

  it('signs a POST policy for the public endpoint with size, exact type, tag and 15 min', async () => {
    const before = Date.now();
    const post = await s3.createPresignedPost({
      key: `posts/${USER}/${ID}.jpg`,
      contentType: 'image/jpeg',
      minBytes: 1,
      maxBytes: POST_PHOTO_MAX_BYTES,
      expiresInSec: 900,
      tags: { orphan: 'true' },
    });
    expect(post.url).toBe('http://10.0.2.2:4566/app-media-local');
    expect(post.fields).toMatchObject({
      key: `posts/${USER}/${ID}.jpg`,
      'Content-Type': 'image/jpeg',
      tagging:
        '<Tagging><TagSet><Tag><Key>orphan</Key><Value>true</Value></Tag></TagSet></Tagging>',
    });
    const policy = JSON.parse(Buffer.from(post.fields.Policy, 'base64').toString());
    expect(policy.conditions).toEqual(
      expect.arrayContaining([
        ['content-length-range', 1, 5242880],
        ['eq', '$Content-Type', 'image/jpeg'],
        { key: `posts/${USER}/${ID}.jpg` },
        { bucket: 'app-media-local' },
      ]),
    );
    const exp = new Date(policy.expiration).getTime();
    expect(exp - before).toBeGreaterThan(899_000 - 2000);
    expect(exp - before).toBeLessThanOrEqual(901_000);
  });

  it('pre-signs GET links for 60 minutes on the public endpoint', async () => {
    const url = await s3.presignGet(`posts/${USER}/${ID}.jpg`, 3600);
    expect(url.startsWith(`http://10.0.2.2:4566/app-media-local/posts/${USER}/${ID}.jpg?`)).toBe(
      true,
    );
    expect(url).toContain('X-Amz-Expires=3600');
  });

  it('HeadObject: 404 → null; other errors propagate; delete and untag call S3', async () => {
    const send = jest.spyOn(internal, 'send') as unknown as jest.Mock;
    send.mockRejectedValueOnce(Object.assign(new Error('nf'), { name: 'NotFound' }));
    await expect(s3.head('k')).resolves.toBeNull();
    send.mockResolvedValueOnce({ ContentLength: 7, ContentType: 'image/png' });
    await expect(s3.head('k')).resolves.toEqual({ size: 7, contentType: 'image/png' });
    send.mockResolvedValueOnce({});
    await expect(s3.head('k')).resolves.toEqual({ size: 0, contentType: null });
    send.mockRejectedValueOnce(new Error('boom'));
    await expect(s3.head('k')).rejects.toThrow('boom');
    send.mockResolvedValue({});
    await s3.deleteObject('k');
    await s3.removeTags('k');
    expect(send.mock.calls.map((c) => c[0].constructor.name)).toEqual(
      expect.arrayContaining(['DeleteObjectCommand', 'DeleteObjectTaggingCommand']),
    );
    send.mockReset();
    send
      .mockResolvedValueOnce({
        Contents: [{ Key: 'a' }, {}],
        IsTruncated: true,
        NextContinuationToken: 't',
      })
      .mockResolvedValueOnce({})
      .mockResolvedValueOnce({ Contents: [], IsTruncated: false });
    await expect(s3.deletePrefix('posts/u/')).resolves.toBe(1);
    send.mockRestore();
  });

  it('escapes tag XML', () => {
    expect(taggingXml({ 'a&b': '<x>"' })).toBe(
      '<Tagging><TagSet><Tag><Key>a&amp;b</Key><Value>&lt;x&gt;&quot;</Value></Tag></TagSet></Tagging>',
    );
  });
});
