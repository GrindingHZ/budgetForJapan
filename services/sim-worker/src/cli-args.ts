/** Argument parsing for the sim CLI (kept separate so tests can import it without running it). */
export interface CliArgs {
  scenario?: string;
  speed?: number;
  url: string;
  list: boolean;
  help: boolean;
}

export function parseArgs(argv: string[], env: NodeJS.ProcessEnv = process.env): CliArgs {
  const args: CliArgs = { url: env['SIM_WORKER_URL'] || 'http://localhost:7070', list: false, help: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i] ?? '';
    const next = (): string => {
      const v = argv[++i];
      if (v === undefined) throw new Error(`${a} needs a value`);
      return v;
    };
    if (a === '--speed' || a === '-s') args.speed = Number(next());
    else if (a.startsWith('--speed=')) args.speed = Number(a.slice('--speed='.length));
    else if (a === '--url' || a === '-u') args.url = next();
    else if (a.startsWith('--url=')) args.url = a.slice('--url='.length);
    else if (a === '--list' || a === '-l') args.list = true;
    else if (a === '--help' || a === '-h') args.help = true;
    else if (a.startsWith('-')) throw new Error(`unknown option ${a}`);
    else if (args.scenario === undefined) args.scenario = a;
    else throw new Error(`unexpected argument ${a}`);
  }
  if (args.speed !== undefined && (!Number.isFinite(args.speed) || args.speed <= 0)) {
    throw new Error('--speed must be a positive number');
  }
  args.url = args.url.replace(/\/+$/, '');
  return args;
}
