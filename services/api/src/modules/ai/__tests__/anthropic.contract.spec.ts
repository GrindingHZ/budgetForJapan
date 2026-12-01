import Anthropic from '@anthropic-ai/sdk';
import { validateSummary } from '../../insights/validate.rules';
import { validateGuesses } from '../../suggestions/suggestions.rules';
import { AI_MAX_RETRIES } from '../ai.module';
import { AnthropicCategoryGuesser } from '../anthropic-category-guesser';
import { AnthropicInsightWriter } from '../anthropic-insight-writer';

/**
 * Manual contract run against the real Claude API (spec 16, P4/P7). Skipped unless both
 * ANTHROPIC_API_KEY and RUN_AI_CONTRACT=1 are set:
 *   RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-... npx jest anthropic.contract
 */
const enabled = Boolean(process.env.ANTHROPIC_API_KEY) && process.env.RUN_AI_CONTRACT === '1';
const run = enabled ? describe : describe.skip;

const SHOPS = [
  'jaya grocer',
  'lotus s',
  '99 speedmart',
  'mydin',
  'zus coffee',
  'tealive',
  'starbucks',
  'mcdonald s',
  'kfc',
  'nasi kandar pelita',
  'grabfood',
  'foodpanda',
  'petronas',
  'shell',
  'rapidkl',
  'tnb',
  'air selangor',
  'unifi',
  'maxis',
  'celcomdigi',
  'netflix',
  'spotify',
  'gsc',
  'tgv cinemas',
  'shopee',
  'lazada',
  'uniqlo',
  'watsons',
  'guardian',
  'klinik mediviron',
  'asnb',
  'kedai runcit ah seng',
  'acme holdings',
];

run('Anthropic contract (real API, manual)', () => {
  jest.setTimeout(120_000);
  let client: Anthropic;
  beforeAll(() => {
    client = new Anthropic({ maxRetries: AI_MAX_RETRIES });
  });

  it('category guess (Haiku): ≤ 50 shops, valid ids and confidences', async () => {
    const guesser = new AnthropicCategoryGuesser(
      client,
      process.env.AI_GUESS_MODEL ?? 'claude-haiku-5-5',
    );
    const answer = await guesser.guess('spent', SHOPS);
    expect(answer).not.toBeNull();
    const valid = validateGuesses('spent', SHOPS, answer!.results);
    expect(valid.length).toBeGreaterThan(SHOPS.length / 2);
    const byKey = new Map(valid.map((v) => [v.key, v.canonicalId]));
    expect(byKey.get('jaya grocer')).toBe('groceries');
    expect(byKey.get('petronas')).toBe('transport');
  });

  it('insight summary (Opus): structured answer that usually passes validation', async () => {
    const writer = new AnthropicInsightWriter(
      client,
      process.env.AI_INSIGHT_MODEL ?? 'claude-opus-5-5',
      0,
    );
    const facts = [
      {
        id: 'F03',
        priority: 2,
        text: 'Food & Dining is up from the average of recent months: RM 812.40 against RM 590.10 (38% more)',
        display: ['RM 812.40', 'RM 590.10', '38%'],
        names: ['November 2026', 'Food & Dining'],
      },
      {
        id: 'F04',
        priority: 5,
        text: 'Top shops by spending: GrabFood RM 320.00 (14 payments); Jaya Grocer RM 210.50 (3 payments)',
        display: ['RM 320.00', '14', 'RM 210.50', '3'],
        names: ['November 2026', 'GrabFood', 'Jaya Grocer'],
      },
    ];
    const draft = await writer.write({
      month: 'November 2026',
      facts: facts.map(({ names: _names, ...f }) => f),
    });
    expect(draft).not.toBeNull();
    const problems = validateSummary(draft!.summary, draft!.factIdsUsed, facts, []);
    // Reported, not asserted: the job falls back to a retry and then the template.
    if (problems.length) console.warn('validation problems:', problems, draft!.summary);
    expect(draft!.factIdsUsed.length).toBeGreaterThan(0);
  });
});
