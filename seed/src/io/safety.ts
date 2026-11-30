/** Hosts the seed may wipe without --force: a developer machine or the compose network. */
export const LOCAL_DB_HOSTS: readonly string[] = ['localhost', '127.0.0.1', '::1', '[::1]', 'postgres'];

/**
 * The seed truncates every app table. It refuses NODE_ENV=production and any database that is
 * not local unless --force is given. Returns the reason to refuse, or null when it may run.
 */
export function refuseReason(args: { nodeEnv: string | undefined; databaseUrl: string; force: boolean }): string | null {
  if (args.force) return null;
  if (args.nodeEnv === 'production') {
    return 'NODE_ENV=production: the seed wipes every table. Use --force only if you mean it.';
  }
  let host: string;
  try {
    host = new URL(args.databaseUrl).hostname;
  } catch {
    return 'DATABASE_URL is not a valid URL.';
  }
  if (!LOCAL_DB_HOSTS.includes(host)) {
    return `DATABASE_URL host "${host}" is not local (${LOCAL_DB_HOSTS.join(', ')}). Use --force to seed it anyway.`;
  }
  return null;
}

/** Clerk: only a development instance key (sk_test_) unless --force. */
export function refuseClerkReason(secretKey: string, force: boolean): string | null {
  if (force || secretKey.startsWith('sk_test_')) return null;
  return 'CLERK_SECRET_KEY is not a development key (sk_test_...). Use --force to create users in that instance.';
}
