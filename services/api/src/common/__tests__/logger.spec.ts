import pino from 'pino';
import { Writable } from 'node:stream';
import { basePinoOptions, pinoHttpParams, redactPaths } from '../logging/logger.config';

describe('logger redaction (TR-SEC-03, TC-SEC-02)', () => {
  it('never writes raw text, caption, email or token', () => {
    const lines: string[] = [];
    const sink = new Writable({
      write(chunk: Buffer, _enc, cb) {
        lines.push(chunk.toString());
        cb();
      },
    });
    const log = pino(basePinoOptions('info'), sink);
    log.info(
      {
        rawNotificationText: 'SPENT RM 12.50 AT SECRET SHOP',
        payment: { rawNotificationText: 'nested raw', caption: 'my caption' },
        user: { email: 'a@example.com' },
        deep: { a: { b: { token: 'tok-123' } } },
        req: { headers: { authorization: 'Bearer abc', 'x-dev-user': 'meiling' } },
      },
      'test',
    );
    const out = lines.join('');
    for (const secret of [
      'SECRET SHOP',
      'nested raw',
      'my caption',
      'a@example.com',
      'tok-123',
      'Bearer abc',
      'meiling',
    ]) {
      expect(out).not.toContain(secret);
    }
    expect(out).toContain('[REDACTED]');
  });

  it('logs only method, path and status for requests', () => {
    const params = pinoHttpParams('info').pinoHttp as {
      serializers: Record<string, (v: unknown) => unknown>;
    };
    expect(
      params.serializers.req({
        id: 'r1',
        method: 'GET',
        url: '/v1/users/search?username=x',
        body: { a: 1 },
      }),
    ).toEqual({ id: 'r1', method: 'GET', url: '/v1/users/search' });
    expect(params.serializers.res({ statusCode: 200, body: 'x' })).toEqual({ statusCode: 200 });
    expect(redactPaths()).toContain('*.caption');
  });
});
