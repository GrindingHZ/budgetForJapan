import { createHash } from 'node:crypto';

/** BR-DUP-02 / Appendix A: 30-minute dedup time bucket. */
export const DEDUP_BUCKET_MS = 30 * 60 * 1000;

/**
 * The phone's dedup key (DedupKeyGenerator, from Koban): sha256 of "package|amount|bucket",
 * amount with 2 decimals and no grouping, bucket = floor(postTimeMs / 30 min).
 */
export function dedupKey(packageName: string, amount: string, postTimeMs: number): string {
  const bucket = Math.floor(postTimeMs / DEDUP_BUCKET_MS);
  return createHash('sha256').update(`${packageName}|${amount}|${bucket}`, 'utf8').digest('hex');
}

/** Manual payments (cash) use "manual:<id>" (payment_repository_impl.dart). */
export function manualDedupKey(paymentId: string): string {
  return `manual:${paymentId}`;
}
