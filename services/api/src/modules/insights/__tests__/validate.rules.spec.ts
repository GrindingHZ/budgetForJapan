import { countSentences, countWords, validateSummary, ValidatableFact } from '../validate.rules';

const FACTS: ValidatableFact[] = [
  {
    id: 'F03',
    display: ['RM 812.40', 'RM 590.10', '38%'],
    names: ['November 2026', 'Food & Dining'],
  },
  {
    id: 'F04',
    display: ['RM 320.00', '6', 'RM 1,204.50'],
    names: ['November 2026', 'GrabFood', '99 Speedmart'],
  },
  { id: 'F10', display: ['2', '6'], names: ['November 2026', 'Lunch Club'] },
];
const PERSONS = ['Ali bin Abu', 'Mei Ling', 'meiling', 'mei@example.com'];
const USED = ['F03', 'F04'];

const GOOD =
  'In November 2026, Food & Dining rose to RM 812.40 from an average of RM 590.10, a change of 38%. ' +
  'Most of that came from GrabFood, where 6 payments added up to RM 320.00.';

const check = (summary: string, used = USED) => validateSummary(summary, used, FACTS, PERSONS);

describe('validateSummary (TR-AI-12, TC-INS-03)', () => {
  it('a good summary passes', () => {
    expect(check(GOOD)).toEqual([]);
    // Digits inside a known name are not numbers; Needs/Wants and weekdays are allowed.
    expect(
      check(
        'Spending at 99 Speedmart reached RM 1,204.50 over 6 payments. Wants and Needs both rose, ' +
          'mostly on Saturday, while Lunch Club put you at rank 2.',
      ),
    ).toEqual([]);
  });

  it('an unknown "RM 123.45" fails', () => {
    expect(check(GOOD.replace('RM 320.00', 'RM 123.45'))).toEqual(['unknown number "RM 123.45"']);
    // A number written differently from the display string is unknown too.
    expect(check(GOOD.replace('RM 320.00', 'RM320'))).toEqual(['unknown number "RM320"']);
    expect(check(GOOD.replace('38%', '40%'))).toEqual(['unknown number "40%"']);
    expect(check(GOOD.replace('6 payments', '7 payments'))).toEqual(['unknown number "7"']);
    expect(check(GOOD.replace('In November 2026', 'In October 2026'))).toEqual([
      'unknown number "October 2026"',
    ]);
  });

  it('"!" fails', () => {
    expect(check(GOOD.replace('RM 320.00.', 'RM 320.00!'))).toContain('no exclamation marks');
  });

  it('a person name fails, and the problem does not quote it', () => {
    const problems = check(GOOD.replace('GrabFood', 'Ali bin Abu'));
    expect(problems).toContain("must not mention a person's name or the user's details");
    expect(problems.join(' ')).not.toMatch(/Ali/);
    expect(check(`${GOOD.slice(0, -1)} for MEILING.`)).toContain(
      "must not mention a person's name or the user's details",
    );
    expect(check(`${GOOD.slice(0, -1)} (mei@example.com).`)).toContain(
      "must not mention a person's name or the user's details",
    );
  });

  it('5 sentences fail; 1 sentence fails; more than 120 words fails', () => {
    expect(check(`${GOOD} It was busy. It was calm. It ended.`)).toEqual([
      'must be 2 to 4 sentences (found 5)',
    ]);
    expect(check('Food & Dining rose to RM 812.40.')).toEqual([
      'must be 2 to 4 sentences (found 1)',
    ]);
    const long = `${GOOD} ${'more '.repeat(100)}words.`;
    expect(check(long)).toEqual([
      expect.stringMatching(/^must be at most 120 words \(found \d+\)$/),
    ]);
  });

  it('one fact id fails; unknown fact ids fail', () => {
    expect(check(GOOD, ['F03'])).toEqual(['must use at least 2 facts (factIdsUsed)']);
    expect(check(GOOD, ['F03', 'F03'])).toEqual(['must use at least 2 facts (factIdsUsed)']);
    expect(check(GOOD, ['F03', 'F99'])).toEqual(['unknown fact id "F99"']);
    expect(check(GOOD, ['F03', 'F04', '<script>'])).toEqual(['unknown fact id']);
  });

  it('names: unknown multi-word names and category names not in the facts fail', () => {
    expect(check(GOOD.replace('GrabFood', 'Mid Valley'))).toEqual(['unknown name "Mid Valley"']);
    expect(check(GOOD.replace('came from GrabFood', 'came from Shopping'))).toEqual([
      'category name "Shopping" is not in the facts',
    ]);
    // A capitalised sentence opener does not make a name.
    expect(
      check('The Food & Dining total was RM 812.40. Your GrabFood total was RM 320.00.'),
    ).toEqual([]);
  });

  it('style: emoji and advice fail', () => {
    expect(check(GOOD.replace('RM 320.00.', 'RM 320.00 🎉.'))).toEqual(['no emoji']);
    expect(check(`${GOOD.slice(0, -1)}, so you should cook more.`)).toEqual([
      'no advice ("you should")',
    ]);
    expect(check(`${GOOD} Consider investing the rest.`)).toEqual(
      expect.arrayContaining(['no advice ("consider investing")']),
    );
  });

  it('counts sentences on ". " and words on whitespace', () => {
    expect(countSentences('A RM 1.50 b. C d. ')).toBe(2);
    expect(countSentences('')).toBe(0);
    expect(countWords('  one two\nthree ')).toBe(3);
  });
});
