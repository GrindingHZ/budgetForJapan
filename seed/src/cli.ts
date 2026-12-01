/**
 * npm run seed      reset the local database and load the 10 personas (spec 15.4)
 * npm run seed:dry  build everything in memory, print the summary, write out/snapshot.json
 *
 * Flags: --dry, --force (non-local DB / production / non-test Clerk key), --keep-seq (do not
 * restart sync_change_seq), --out <file> (snapshot path).
 * Env: DATABASE_URL, SEED_NOW, CROWD_HASH_SECRET, S3_BUCKET/S3_ENDPOINT/AWS_*, CLERK_SECRET_KEY.
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import pg from 'pg';
import { SEED_ROOT } from './data/load.js';
import { DEFAULT_CROWD_HASH_SECRET, DEFAULT_NOW, generate, snapshotHash, snapshotJson } from './generate/index.js';
import { summarize } from './generate/summary.js';
import { emailOf } from './generate/users.js';
import { DEFAULT_CLERK_API_URL, ensureClerkUsers } from './io/clerk.js';
import { tablesForRun, writeSnapshot } from './io/db.js';
import { s3SettingsFromEnv, uploadPhotos } from './io/s3.js';
import { refuseClerkReason, refuseReason } from './io/safety.js';

export const DEFAULT_DATABASE_URL = 'postgres://bolui:bolui@localhost:5433/bolui';

interface Args {
  dry: boolean;
  force: boolean;
  keepSeq: boolean;
  out: string;
}

function parseArgs(argv: string[]): Args {
  const args: Args = { dry: false, force: false, keepSeq: false, out: join(SEED_ROOT, 'out', 'snapshot.json') };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--dry') args.dry = true;
    else if (a === '--force') args.force = true;
    else if (a === '--keep-seq') args.keepSeq = true;
    else if (a === '--out') args.out = resolve(argv[++i] ?? '');
    else throw new Error(`unknown argument ${a}`);
  }
  return args;
}

const log = (m: string) => console.log(m);

async function main(): Promise<number> {
  const args = parseArgs(process.argv.slice(2));
  const env = process.env;
  const now = env['SEED_NOW'] || DEFAULT_NOW;
  const crowdSecret = env['CROWD_HASH_SECRET'] || DEFAULT_CROWD_HASH_SECRET;
  const databaseUrl = env['DATABASE_URL'] || DEFAULT_DATABASE_URL;

  if (!args.dry) {
    const reason = refuseReason({ nodeEnv: env['NODE_ENV'], databaseUrl, force: args.force });
    if (reason) {
      console.error(`Refusing to seed: ${reason}`);
      return 2;
    }
  }

  const { snapshot } = generate({ now, crowdSecret });
  mkdirSync(dirname(args.out), { recursive: true });
  writeFileSync(args.out, snapshotJson(snapshot));
  log(summarize(snapshot));
  log('');
  log(`Snapshot: ${args.out}`);
  log(`Snapshot sha256: ${snapshotHash(snapshot)}`);
  if (crowdSecret !== DEFAULT_CROWD_HASH_SECRET) log('Note: CROWD_HASH_SECRET is not the local default; the API must use the same value.');
  if (args.dry) {
    log('Dry run: the database, S3 and Clerk were not touched.');
    return 0;
  }

  // TR-SEED-04: Clerk development instance, or dev auth (X-Dev-User) without a key.
  let clerkIds = new Map<string, string>();
  const clerkKey = env['CLERK_SECRET_KEY'];
  if (clerkKey) {
    const reason = refuseClerkReason(clerkKey, args.force);
    if (reason) {
      console.error(`Refusing to seed: ${reason}`);
      return 2;
    }
    clerkIds = await ensureClerkUsers(
      snapshot.tables.users.map((u) => ({ username: u.username, displayName: u.display_name, email: emailOf(u.username) })),
      clerkKey,
      (url, init) => fetch(url, init),
      env['CLERK_API_URL'] || DEFAULT_CLERK_API_URL,
    );
    log(`Clerk: ${clerkIds.size} personas found or created (sign in with <username>+clerk_test@example.com, code 424242).`);
  } else {
    log('Clerk: CLERK_SECRET_KEY not set, skipped. Users keep clerk_user_id seed_<username>; sign in with AUTH_MODE=dev and X-Dev-User: <username>.');
  }

  let photosUploaded = false;
  const s3 = s3SettingsFromEnv(env);
  if (!s3) log('WARN: S3_BUCKET not set; posts are seeded without photos.');
  else {
    photosUploaded = await uploadPhotos(s3, snapshot.photos, log);
    if (photosUploaded) log(`S3: uploaded ${snapshot.photos.length} photos to ${s3.bucket}.`);
  }

  const client = new pg.Client({ connectionString: databaseUrl });
  await client.connect();
  try {
    const counts = await writeSnapshot(client, tablesForRun(snapshot, { clerkIds, photosUploaded }), {
      restartSequence: !args.keepSeq,
    });
    log('');
    log(`Database ${new URL(databaseUrl).host}: ${Object.entries(counts).map(([k, v]) => `${k}=${v}`).join(', ')}`);
    if (!args.keepSeq) log('sync_change_seq restarted at 1: phones that synced before must sign out and in again (full pull).');
  } finally {
    await client.end();
  }
  return 0;
}

main().then(
  (code) => process.exit(code),
  (err: unknown) => {
    console.error(err instanceof Error ? err.message : err);
    process.exit(1);
  },
);
