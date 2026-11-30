/**
 * Triggers a scenario run on a running sim-worker.
 *   npm run sim -- <scenario> [--speed 2] [--url http://localhost:7070]
 *   npm run sim -- --list
 */
import { parseArgs, type CliArgs } from './cli-args.js';

const USAGE = 'usage: npm run sim -- <scenario> [--speed 2] [--url http://localhost:7070] | --list';

async function main(): Promise<number> {
  let args: CliArgs;
  try {
    args = parseArgs(process.argv.slice(2));
  } catch (e) {
    console.error(`${(e as Error).message}\n${USAGE}`);
    return 2;
  }
  if (args.help) {
    console.log(USAGE);
    return 0;
  }
  if (args.list || args.scenario === undefined) {
    const res = await fetch(`${args.url}/v1/scenarios`);
    const list = (await res.json()) as { name: string; steps?: number; description?: string; error?: string }[];
    for (const s of list) console.log(`${s.name.padEnd(18)} ${s.error ? `INVALID: ${s.error}` : `${s.steps} steps  ${s.description ?? ''}`}`);
    if (args.scenario === undefined && !args.list) {
      console.error(USAGE);
      return 2;
    }
    return 0;
  }
  const res = await fetch(`${args.url}/v1/scenarios/${encodeURIComponent(args.scenario)}/run`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(args.speed !== undefined ? { speed: args.speed } : {}),
  });
  const body = (await res.json()) as Record<string, unknown>;
  if (!res.ok) {
    console.error(`sim-worker ${res.status}: ${JSON.stringify(body)}`);
    return 1;
  }
  console.log(
    `started "${String(body['scenario'])}" run ${String(body['runId'])}: ${String(body['steps'])} steps over ${String(body['durationMs'])} ms (speed ${String(body['speed'])})`,
  );
  return 0;
}

main().then(
  (code) => process.exit(code),
  (err: unknown) => {
    console.error(`sim failed: ${(err as Error).message}`);
    process.exit(1);
  },
);
