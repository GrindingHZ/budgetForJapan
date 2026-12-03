import Anthropic from '@anthropic-ai/sdk';
import { AI_EXTRACT_MODEL, AI_INSIGHT_MODEL } from '../../../config/app-config';
import { validateExtractions } from '../../capture/capture.rules';
import { validateSummary } from '../../insights/validate.rules';
import { AI_MAX_RETRIES } from '../ai.module';
import { AnthropicCaptureExtractor } from '../anthropic-capture-extractor';
import { AnthropicInsightWriter } from '../anthropic-insight-writer';

/**
 * Manual contract run against the real Claude API (spec 16, P4/P7). Skipped unless both
 * ANTHROPIC_API_KEY and RUN_AI_CONTRACT=1 are set:
 *   RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-... npx jest anthropic.contract
 */
const enabled = Boolean(process.env.ANTHROPIC_API_KEY) && process.env.RUN_AI_CONTRACT === '1';
const run = enabled ? describe : describe.skip;

const NOTES = [
  {
    id: 'a',
    app: 'my.com.tngdigital.ewallet',
    title: "Touch 'n Go eWallet",
    text: 'RM 0.10 received from TANING MARIO for [ME]',
    postedAt: null,
  },
  {
    id: 'b',
    app: 'com.google.android.apps.walletnfcrel',
    title: 'ZUS Coffee',
    text: 'RM 9.90 with Visa •••• 1234',
    postedAt: null,
  },
  {
    id: 'c',
    app: 'com.maybank2u.life',
    title: 'MAE',
    text: 'You have successfully transferred RM 100.00 to [ME] (Maybank Savings ****5678).',
    postedAt: null,
  },
  {
    id: 'd',
    app: 'my.com.tngdigital.ewallet',
    title: "Touch 'n Go eWallet",
    text: 'Get 20% cashback this weekend! Pay with TNG eWallet at participating stores.',
    postedAt: null,
  },
  {
    id: 'e',
    app: 'com.maybank2u.life',
    title: 'MAE',
    text: 'You have received RM45.00 from LIM JIA WEI.',
    postedAt: null,
  },
];

run('Anthropic contract (real API, manual)', () => {
  jest.setTimeout(120_000);
  let client: Anthropic;
  beforeAll(() => {
    client = new Anthropic({ maxRetries: AI_MAX_RETRIES });
  });

  it('capture extract (Haiku): one call reads the whole payment of each notification', async () => {
    const extractor = new AnthropicCaptureExtractor(client, AI_EXTRACT_MODEL);
    const answer = await extractor.extract(NOTES);
    expect(answer).not.toBeNull();
    const byId = new Map(
      validateExtractions(
        NOTES.map((n) => n.id),
        answer!.results,
      ).map((r) => [r.id, r]),
    );
    expect(byId.get('a')).toMatchObject({
      type: 'received',
      amountSen: 10,
      counterparty: 'TANING MARIO',
      counterpartyKind: 'person',
    });
    expect(byId.get('b')).toMatchObject({ type: 'spent', amountSen: 990, categoryId: 'food' });
    expect(byId.get('c')?.counterpartyKind).toBe('own_account');
    expect(byId.get('d')?.isPayment).toBe(false);
    expect(byId.get('e')).toMatchObject({
      type: 'received',
      amountSen: 4500,
      counterparty: 'LIM JIA WEI',
      counterpartyKind: 'person',
      categoryId: null,
    });
  });

  it('insight summary (Opus): structured answer that usually passes validation', async () => {
    const writer = new AnthropicInsightWriter(client, AI_INSIGHT_MODEL, 0);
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
