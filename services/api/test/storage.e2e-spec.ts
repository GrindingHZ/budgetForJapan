import { CreateBucketCommand, HeadObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { INestApplication, INestApplicationContext } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { GenericContainer, StartedTestContainer, Wait } from 'testcontainers';
import { Clock } from '../src/common/time/clock';
import { AppConfig } from '../src/config/app-config';
import { CleanupService } from '../src/jobs/cleanup/cleanup.service';
import { JobsModule } from '../src/jobs/jobs.module';
import { ObjectStorage } from '../src/modules/media/object-storage';
import { api, startApp, testEnv } from './helpers/app';
import { socialUser, syncPayments } from './helpers/social';
import { uuidv7 } from './helpers/sync';

const BUCKET = 'app-media-e2e';
const REGION = 'ap-southeast-1';

/** A tiny JPEG: SOI, JFIF APP0, EOI. */
const JPEG = Buffer.from([
  0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01,
  0x00, 0x01, 0x00, 0x00, 0xff, 0xd9,
]);

/** Real S3 behaviour (LocalStack with signature checks on) for the pre-signed PUT flow. */
describe('Photo storage against S3 (TR-MED-01/02, TC-PST-07/08)', () => {
  let localstack: StartedTestContainer;
  let app: INestApplication;
  let s3: S3Client;
  let env: Record<string, string>;

  beforeAll(async () => {
    localstack = await new GenericContainer('localstack/localstack:4.9')
      .withEnvironment({ SERVICES: 's3', S3_SKIP_SIGNATURE_VALIDATION: '0' })
      .withExposedPorts(4566)
      .withWaitStrategy(Wait.forLogMessage('Ready.'))
      .withStartupTimeout(120_000)
      .start();
    const endpoint = `http://${localstack.getHost()}:${localstack.getMappedPort(4566)}`;
    env = {
      S3_ENDPOINT: endpoint,
      S3_BUCKET: BUCKET,
      AWS_REGION: REGION,
      AWS_ACCESS_KEY_ID: 'test',
      AWS_SECRET_ACCESS_KEY: 'test',
    };
    s3 = new S3Client({
      region: REGION,
      endpoint,
      forcePathStyle: true,
      credentials: { accessKeyId: 'test', secretAccessKey: 'test' },
    });
    await s3.send(
      new CreateBucketCommand({
        Bucket: BUCKET,
        CreateBucketConfiguration: { LocationConstraint: REGION },
      }),
    );
    ({ app } = await startApp(env));
  }, 180_000);

  afterAll(async () => {
    await app?.close();
    s3?.destroy();
    await localstack?.stop();
  });

  const share = (username: string, paymentId: string, photoKey: string) =>
    api(app, username)
      .post('/v1/posts')
      .send({ id: uuidv7(), paymentId, photoKey, audience: { friends: true, groupIds: [] } });

  const uploadUrl = async (username: string, contentType = 'image/jpeg', sizeBytes = 1000) =>
    (
      await api(app, username)
        .post('/v1/media/post-photo')
        .send({ contentType, sizeBytes })
        .expect(201)
    ).body as { url: string; method: string; headers: Record<string, string>; key: string };

  const exists = async (key: string) =>
    s3.send(new HeadObjectCommand({ Bucket: BUCKET, Key: key })).then(
      () => true,
      () => false,
    );

  it('PUT the photo to the signed URL, post it, view it; S3 refuses another type or an expired URL; HeadObject refuses > 5 MB; cleanup deletes orphans', async () => {
    const u = await socialUser(app, 'st');
    const [p1, p2] = await syncPayments(app, u, [{}, {}]);

    const up = await uploadUrl(u.username);
    expect(up.method).toBe('PUT');
    const put = await fetch(up.url, { method: 'PUT', headers: up.headers, body: JPEG });
    expect(put.status).toBe(200);
    const post = await share(u.username, p1, up.key).expect(201);
    const view = await fetch(post.body.photoUrl);
    expect(view.status).toBe(200);
    expect(Buffer.from(await view.arrayBuffer())).toEqual(JPEG);

    const wrong = await uploadUrl(u.username, 'image/png');
    const wrongPut = await fetch(wrong.url, {
      method: 'PUT',
      headers: { 'Content-Type': 'image/jpeg' },
      body: JPEG,
    });
    expect(wrongPut.status).toBe(403);
    expect(await exists(wrong.key)).toBe(false);

    const expired = await app.get(ObjectStorage).presignPut({
      key: `posts/${u.id}/${uuidv7()}.jpg`,
      contentType: 'image/jpeg',
      expiresInSec: 1,
    });
    await new Promise((r) => setTimeout(r, 2_100));
    const late = await fetch(expired.url, { method: 'PUT', headers: expired.headers, body: JPEG });
    expect(late.status).toBe(403);

    const big = await uploadUrl(u.username);
    const bigPut = await fetch(big.url, {
      method: 'PUT',
      headers: big.headers,
      body: Buffer.alloc(5 * 1024 * 1024 + 1, 0xff),
    });
    expect(bigPut.status).toBe(200);
    const refused = await share(u.username, p2, big.key).expect(413);
    expect(refused.body.error.code).toBe('PAYLOAD_TOO_LARGE');

    let jobs: INestApplicationContext | undefined;
    try {
      jobs = await NestFactory.createApplicationContext(
        JobsModule.register(AppConfig.fromEnv(testEnv(env))),
        { logger: false },
      );
      jest.spyOn(jobs.get(Clock), 'now').mockReturnValue(new Date(Date.now() + 25 * 3_600_000));
      const report = await jobs.get(CleanupService).run();
      expect(report.orphanPhotosDeleted).toBeGreaterThanOrEqual(1);
    } finally {
      await jobs?.close();
    }
    expect(await exists(up.key)).toBe(true);
    expect(await exists(big.key)).toBe(false);
  });
});
