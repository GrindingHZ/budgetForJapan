import { createHash } from 'node:crypto';

/** Stable 63-bit advisory lock key per job name (TR-JOB-01), as a decimal string for pg. */
export function advisoryLockKey(jobName: string): string {
  const digest = createHash('sha256').update(`bolui-job:${jobName}`).digest();
  return (digest.readBigUInt64BE(0) & 0x7fffffffffffffffn).toString();
}
