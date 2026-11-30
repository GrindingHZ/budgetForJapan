import { generateKeyPairSync, KeyObject, sign } from 'node:crypto';

export interface TestKeyPair {
  publicPem: string;
  privateKey: KeyObject;
}

/** An RSA key pair standing in for one Clerk instance (dev or prod). */
export function makeInstanceKeys(): TestKeyPair {
  const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  return { publicPem: publicKey.export({ type: 'spki', format: 'pem' }).toString(), privateKey };
}

const b64 = (v: object) => Buffer.from(JSON.stringify(v)).toString('base64url');

/** A Clerk-like session token (RS256). */
export function signSessionToken(
  keys: TestKeyPair,
  claims: { sub: string; azp?: string; expiresInSec?: number },
): string {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: 'RS256', typ: 'JWT', kid: 'ins_test' };
  const payload: Record<string, unknown> = {
    sub: claims.sub,
    iat: now - 5,
    nbf: now - 10,
    exp: now + (claims.expiresInSec ?? 60),
    iss: 'https://clerk.test.bolui',
    sid: 'sess_test',
  };
  if (claims.azp) payload.azp = claims.azp;
  const input = `${b64(header)}.${b64(payload)}`;
  const signature = sign('RSA-SHA256', Buffer.from(input), keys.privateKey).toString('base64url');
  return `${input}.${signature}`;
}
