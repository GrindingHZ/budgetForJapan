import { describe, expect, it } from 'vitest';
import { parseArgs } from '../src/cli-args.js';

describe('sim CLI arguments', () => {
  it('parses scenario, speed and url', () => {
    expect(parseArgs(['morning', '--speed', '2', '--url', 'http://10.0.2.2:7070/'], {})).toEqual({
      scenario: 'morning',
      speed: 2,
      url: 'http://10.0.2.2:7070',
      list: false,
      help: false,
    });
    expect(parseArgs(['--speed=4', 'reload', '--url=http://x:1'], {})).toMatchObject({ scenario: 'reload', speed: 4, url: 'http://x:1' });
  });

  it('defaults the url from SIM_WORKER_URL, then localhost:7070', () => {
    expect(parseArgs(['morning'], {}).url).toBe('http://localhost:7070');
    expect(parseArgs(['morning'], { SIM_WORKER_URL: 'http://sim:7070' }).url).toBe('http://sim:7070');
  });

  it('rejects bad input', () => {
    expect(() => parseArgs(['morning', '--speed', '0'], {})).toThrow();
    expect(() => parseArgs(['morning', '--speed'], {})).toThrow();
    expect(() => parseArgs(['a', 'b'], {})).toThrow();
    expect(() => parseArgs(['--what'], {})).toThrow();
  });
});
