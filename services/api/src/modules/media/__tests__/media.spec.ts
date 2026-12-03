import { s3ClientFor } from '../media.module';
import {
  avatarKey,
  avatarKeyProblem,
  isPostPhotoType,
  keysWrittenBefore,
  photoKeyProblem,
  POST_PHOTO_MAX_BYTES,
  postPhotoKey,
  storedPhotoProblem,
  uploadProblem,
} from '../media.rules';
import { MediaService } from '../media.service';
import { InMemoryObjectStorage, S3ObjectStorage, StorageRefusal } from '../object-storage';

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

  it('avatar keys are avatars/{userId}/{uuid}.{jpg|png}, the caller’s only', () => {
    expect(avatarKey(USER.toUpperCase(), ID, 'image/jpeg')).toBe(`avatars/${USER}/${ID}.jpg`);
    expect(avatarKeyProblem(USER, `avatars/${USER}/${ID}.png`)).toBeNull();
    expect(avatarKeyProblem(USER, `avatars/${OTHER}/${ID}.jpg`)).toBe('not_yours');
    // A post photo key is not an avatar key, and the other way round.
    expect(avatarKeyProblem(USER, `posts/${USER}/${ID}.jpg`)).toBe('format');
    expect(photoKeyProblem(USER, `avatars/${USER}/${ID}.jpg`)).toBe('format');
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

  it('keysWrittenBefore keeps objects strictly older than the cutoff', () => {
    const cutoff = new Date('2026-12-01T00:00:00Z');
    const objects = [
      { key: 'old', lastModified: new Date('2026-11-30T23:59:59Z') },
      { key: 'edge', lastModified: cutoff },
      { key: 'new', lastModified: new Date('2026-12-01T00:00:01Z') },
    ];
    expect(keysWrittenBefore(objects, cutoff)).toEqual(['old']);
  });
});

describe('MediaService', () => {
  const storage = new InMemoryObjectStorage();
  const svc = new MediaService(storage);

  it('signs a 15-minute PUT for the exact content type; refuses big or other types', async () => {
    const before = Date.now();
    const up = await svc.createPostPhotoUpload(USER, { contentType: 'image/png', sizeBytes: 100 });
    expect(up.key).toMatch(new RegExp(`^posts/${USER}/[0-9a-f-]{36}\\.png$`));
    expect(up.method).toBe('PUT');
    expect(up.headers).toEqual({ 'Content-Type': 'image/png' });
    expect(up.url).toContain('X-Amz-Expires=900');
    const ms = new Date(up.expiresAt).getTime() - before;
    expect(ms).toBeGreaterThanOrEqual(899_000);
    expect(ms).toBeLessThanOrEqual(901_000);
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

  it('verifies with HeadObject (the size limit), links and deletes photos', async () => {
    const up = await svc.createPostPhotoUpload(USER, { contentType: 'image/jpeg', sizeBytes: 100 });
    await expect(svc.verifyPostPhoto(USER, up.key)).rejects.toMatchObject({
      details: { reason: 'missing' },
    });
    storage.simulatePut(up.url, { size: 100, contentType: 'image/jpeg' });
    await expect(svc.verifyPostPhoto(USER, up.key)).resolves.toBeUndefined();
    await expect(svc.verifyPostPhoto(OTHER, up.key)).rejects.toMatchObject({
      details: { reason: 'not_yours' },
    });
    const big = await svc.createPostPhotoUpload(USER, { contentType: 'image/jpeg', sizeBytes: 9 });
    storage.simulatePut(big.url, { size: POST_PHOTO_MAX_BYTES + 1, contentType: 'image/jpeg' });
    await expect(svc.verifyPostPhoto(USER, big.key)).rejects.toMatchObject({
      code: 'PAYLOAD_TOO_LARGE',
    });
    const odd = `posts/${USER}/${ID}.jpg`;
    storage.putObject(odd, { size: 10, contentType: 'image/png' });
    await expect(svc.verifyPostPhoto(USER, odd)).rejects.toMatchObject({
      details: { reason: 'type' },
    });

    expect(await svc.photoUrl(up.key)).toContain('X-Amz-Expires=3600');
    await svc.deletePhoto(up.key);
    await expect(storage.head(up.key)).resolves.toBeNull();
  });

  it('deletes unreferenced photos older than the cutoff, page by page', async () => {
    const s = new InMemoryObjectStorage();
    const media = new MediaService(s);
    const cutoff = new Date('2026-12-01T00:00:00Z');
    const old = new Date('2026-11-29T00:00:00Z');
    const fresh = new Date('2026-12-01T12:00:00Z');
    for (let i = 0; i < 1001; i++) {
      s.putObject(`posts/${USER}/old-${String(i).padStart(4, '0')}.jpg`, { lastModified: old });
    }
    s.putObject(`posts/${USER}/used.jpg`, { lastModified: old });
    s.putObject(`posts/${USER}/fresh.jpg`, { lastModified: fresh });
    s.putObject('avatars/x.jpg', { lastModified: old });
    const referenced = jest.fn(async (keys: string[]) => {
      expect(keys.length).toBeLessThanOrEqual(1000);
      return new Set(keys.filter((k) => k.endsWith('used.jpg')));
    });
    await expect(media.deleteOrphanPhotos(cutoff, referenced)).resolves.toBe(1001);
    expect(referenced).toHaveBeenCalledTimes(2);
    expect([...s.objects].sort()).toEqual([
      'avatars/x.jpg',
      `posts/${USER}/fresh.jpg`,
      `posts/${USER}/used.jpg`,
    ]);
    await expect(media.deleteOrphanPhotos(cutoff, referenced)).resolves.toBe(0);
  });
});

describe('MediaService avatars', () => {
  it('signs an avatar PUT under avatars/{userId}/ with the same limits, verifies it, links it', async () => {
    const s = new InMemoryObjectStorage();
    const media = new MediaService(s);
    const up = await media.createAvatarUpload(USER, { contentType: 'image/jpeg', sizeBytes: 50 });
    expect(up.key).toMatch(new RegExp(`^avatars/${USER}/[0-9a-f-]{36}\\.jpg$`));
    expect(up.url).toContain('X-Amz-Expires=900');
    await expect(
      media.createAvatarUpload(USER, {
        contentType: 'image/jpeg',
        sizeBytes: POST_PHOTO_MAX_BYTES + 1,
      }),
    ).rejects.toMatchObject({ code: 'PAYLOAD_TOO_LARGE' });
    await expect(media.verifyAvatar(USER, up.key)).rejects.toMatchObject({
      details: { reason: 'missing' },
    });
    s.simulatePut(up.url, { size: 50, contentType: 'image/jpeg' });
    await expect(media.verifyAvatar(USER, up.key)).resolves.toBeUndefined();
    await expect(media.verifyAvatar(OTHER, up.key)).rejects.toMatchObject({
      details: { reason: 'not_yours' },
    });
    expect(await media.avatarUrl(up.key)).toContain('X-Amz-Expires=3600');
    expect(await media.avatarUrl(null)).toBeNull();
  });

  it('deletes avatar uploads no user uses, and never post photos', async () => {
    const s = new InMemoryObjectStorage();
    const media = new MediaService(s);
    const old = new Date('2026-11-29T00:00:00Z');
    s.putObject(`avatars/${USER}/used.jpg`, { lastModified: old });
    s.putObject(`avatars/${USER}/orphan.jpg`, { lastModified: old });
    s.putObject(`posts/${USER}/photo.jpg`, { lastModified: old });
    const deleted = await media.deleteOrphanAvatars(
      new Date('2026-12-01T00:00:00Z'),
      async (keys) => new Set(keys.filter((k) => k.endsWith('used.jpg'))),
    );
    expect(deleted).toBe(1);
    expect([...s.objects].sort()).toEqual([`avatars/${USER}/used.jpg`, `posts/${USER}/photo.jpg`]);
  });
});

describe('InMemoryObjectStorage PUT checks (TC-PST-07/08)', () => {
  it('refuses an expired URL, another content type and an unknown URL; not the size', async () => {
    const s = new InMemoryObjectStorage();
    const put = await s.presignPut({
      key: 'posts/u/a.jpg',
      contentType: 'image/jpeg',
      expiresInSec: 60,
    });
    const code = (fn: () => unknown) => {
      try {
        fn();
        return 'ok';
      } catch (e) {
        return (e as StorageRefusal).code;
      }
    };
    const jpeg = { size: 5, contentType: 'image/jpeg' };
    expect(code(() => s.simulatePut(put.url, jpeg, new Date(Date.now() + 61_000)))).toBe(
      'AccessDenied',
    );
    expect(code(() => s.simulatePut(put.url, { size: 5, contentType: 'image/png' }))).toBe(
      'SignatureDoesNotMatch',
    );
    expect(code(() => s.simulatePut(put.url.replace('a.jpg', 'b.jpg'), jpeg))).toBe(
      'SignatureDoesNotMatch',
    );
    expect(
      code(() => s.simulatePut(put.url, { size: 50_000_000, contentType: 'image/jpeg' })),
    ).toBe('ok');
    await expect(s.head('posts/u/a.jpg')).resolves.toEqual({
      size: 50_000_000,
      contentType: 'image/jpeg',
    });
    s.putObject('posts/u/b.jpg');
    s.putObject('posts/v/c.jpg');
    expect(await s.deletePrefix('posts/u/')).toBe(2);
    expect([...s.objects]).toEqual(['posts/v/c.jpg']);
  });
});

describe('S3ObjectStorage (TR-MED-01, TR-NET-04)', () => {
  const s3Config = {
    bucket: 'app-media-local',
    region: 'ap-southeast-1',
    forcePathStyle: true,
    credentials: { accessKeyId: 'test', secretAccessKey: 'test' },
  };
  const internal = s3ClientFor(s3Config, 'http://localstack:4566');
  const pub = s3ClientFor(s3Config, 'http://10.0.2.2:4566');
  const s3 = new S3ObjectStorage(internal, 'app-media-local', pub);
  const key = `posts/${USER}/${ID}.jpg`;

  it('signs a 15-minute PUT on the public endpoint that covers Content-Type', async () => {
    const before = Date.now();
    const put = await s3.presignPut({ key, contentType: 'image/jpeg', expiresInSec: 900 });
    expect(put.url.startsWith(`http://10.0.2.2:4566/app-media-local/${key}?`)).toBe(true);
    const q = new URL(put.url).searchParams;
    expect(q.get('X-Amz-Expires')).toBe('900');
    expect(q.get('X-Amz-SignedHeaders')).toBe('content-type;host');
    expect(q.get('X-Amz-Credential')).toMatch(/^test\/\d{8}\/ap-southeast-1\/s3\/aws4_request$/);
    expect(put.url.toLowerCase()).not.toContain('checksum');
    expect(put.headers).toEqual({ 'Content-Type': 'image/jpeg' });
    expect(put.expiresAt.getTime() - before).toBeGreaterThanOrEqual(899_000);
  });

  it('pre-signs GET links for 60 minutes on the public endpoint', async () => {
    const url = await s3.presignGet(key, 3600);
    expect(url.startsWith(`http://10.0.2.2:4566/app-media-local/${key}?`)).toBe(true);
    expect(url).toContain('X-Amz-Expires=3600');
  });

  it('HeadObject: 404 → null; other errors propagate', async () => {
    const send = jest.spyOn(internal, 'send') as unknown as jest.Mock;
    send.mockRejectedValueOnce(Object.assign(new Error('nf'), { name: 'NotFound' }));
    await expect(s3.head('k')).resolves.toBeNull();
    send.mockResolvedValueOnce({ ContentLength: 7, ContentType: 'image/png' });
    await expect(s3.head('k')).resolves.toEqual({ size: 7, contentType: 'image/png' });
    send.mockResolvedValueOnce({});
    await expect(s3.head('k')).resolves.toEqual({ size: 0, contentType: null });
    send.mockRejectedValueOnce(new Error('boom'));
    await expect(s3.head('k')).rejects.toThrow('boom');
    send.mockRestore();
  });

  it('lists page by page and deletes in batches', async () => {
    const send = jest.spyOn(internal, 'send') as unknown as jest.Mock;
    const t = new Date('2026-11-01T00:00:00Z');
    send
      .mockResolvedValueOnce({
        Contents: [{ Key: 'a', LastModified: t }, {}],
        IsTruncated: true,
        NextContinuationToken: 't',
      })
      .mockResolvedValueOnce({ Contents: [{ Key: 'b', LastModified: t }], IsTruncated: false });
    const pages: unknown[] = [];
    for await (const page of s3.listPages('posts/')) pages.push(page);
    expect(pages).toEqual([[{ key: 'a', lastModified: t }], [{ key: 'b', lastModified: t }]]);
    expect(send.mock.calls[1][0].input).toMatchObject({ Prefix: 'posts/', ContinuationToken: 't' });

    send.mockReset();
    send
      .mockResolvedValueOnce({
        Contents: [{ Key: 'a' }],
        IsTruncated: true,
        NextContinuationToken: 't',
      })
      .mockResolvedValueOnce({})
      .mockResolvedValueOnce({ Contents: [], IsTruncated: false });
    await expect(s3.deletePrefix('posts/u/')).resolves.toBe(1);
    expect(send.mock.calls[1][0].input).toEqual({
      Bucket: 'app-media-local',
      Delete: { Objects: [{ Key: 'a' }], Quiet: true },
    });

    send.mockReset();
    send.mockResolvedValue({});
    await s3.deleteObject('k');
    await s3.deleteObjects([]);
    expect(send.mock.calls.map((c) => c[0].constructor.name)).toEqual(['DeleteObjectCommand']);
    send.mockRestore();
  });
});
