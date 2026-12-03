import { DEFAULT_CATEGORIES } from '../../categories/categories.rules';
import {
  bucketStatus,
  buildFacts,
  DEFAULT_TARGETS,
  Fact,
  FactCategory,
  FactPayment,
  FactsInput,
  factsWindowStart,
  monthTotals,
} from '../facts.rules';

const CATS: FactCategory[] = DEFAULT_CATEGORIES.map((c) => ({
  id: c.id,
  name: c.name,
  type: c.type,
  bucket: c.bucket,
  countsAsIncome: c.countsAsIncome,
}));

let seq = 0;
function pay(amount: string, paidAt: string, o: Partial<FactPayment> = {}): FactPayment {
  seq += 1;
  return {
    amount,
    type: 'spent',
    categoryId: 'food',
    counterpartyKey: `shop ${seq}`,
    counterpartyName: `Shop ${seq}`,
    counterpartyClass: 'business',
    paidAt: new Date(paidAt),
    ...o,
  };
}

/** A Tuesday noon (MYT) in each month. */
const NOV = '2026-11-10T04:00:00.000Z';
const OCT = '2026-10-13T04:00:00.000Z';
const SEP = '2026-09-15T04:00:00.000Z';
const AUG = '2026-08-11T04:00:00.000Z';
const salary = (amount: string, at: string) =>
  pay(amount, at, {
    type: 'received',
    categoryId: 'income',
    counterpartyKey: 'acme',
    counterpartyName: 'Acme',
  });

function facts(payments: FactPayment[], extra: Partial<FactsInput> = {}): Fact[] {
  return buildFacts({
    month: '2026-11',
    payments,
    categories: CATS,
    targets: DEFAULT_TARGETS,
    ranks: [],
    ...extra,
  });
}
const get = (list: Fact[], id: string) => list.find((f) => f.id === id);

describe('facts.rules: plan totals (BR-BUD-03..06)', () => {
  it('BR-BUD-12 worked example and the F01 statuses', () => {
    const list = facts([
      salary('5000.00', NOV),
      pay('2300.00', NOV, { categoryId: 'groceries' }),
      pay('1700.00', NOV, { categoryId: 'food' }),
      pay('500.00', NOV, { categoryId: 'savings' }),
    ]);
    const f01 = get(list, 'F01')!;
    expect(f01.text).toBe(
      'Needs: RM 2,300.00 of the RM 2,500.00 target (92%, close to limit); ' +
        'Wants: RM 1,700.00 of the RM 1,500.00 target (113%, over); ' +
        'Savings (leftover): RM 1,000.00 against the RM 1,000.00 target (on track); ' +
        'moved to savings: RM 500.00',
    );
    expect(f01.display).toEqual([
      'RM 2,300.00',
      'RM 2,500.00',
      '92%',
      'RM 1,700.00',
      'RM 1,500.00',
      '113%',
      'RM 1,000.00',
      'RM 500.00',
    ]);
    expect(f01.names).toEqual(['November 2026']);
  });

  it('F01 needs Income > 0; savings short and over-by texts', () => {
    expect(get(facts([pay('10.00', NOV)]), 'F01')).toBeUndefined();
    const short = get(facts([salary('1000.00', NOV), pay('900.00', NOV)]), 'F01')!;
    expect(short.text).toContain(
      'Savings (leftover): RM 100.00 against the RM 200.00 target (short by RM 100.00)',
    );
    const over = get(facts([salary('100.00', NOV), pay('300.00', NOV)]), 'F01')!;
    expect(over.text).toContain(
      'Savings (leftover): over by RM 200.00 against the RM 20.00 target',
    );
    const zero = get(
      facts([salary('100.00', NOV), pay('10.00', NOV)], {
        targets: { needs: 0, wants: 80, savings: 20 },
      }),
      'F01',
    )!;
    expect(zero.text).toContain('Needs: RM 0.00 with no target set (on track)');
  });

  it('BR-BUD-08 thresholds in integers: 79.99% on track, 80% close, 100% over', () => {
    expect(bucketStatus(7999n, 10000n)).toBe('on track');
    expect(bucketStatus(8000n, 10000n)).toBe('close to limit');
    expect(bucketStatus(9999n, 10000n)).toBe('close to limit');
    expect(bucketStatus(10000n, 10000n)).toBe('over');
    expect(bucketStatus(1n, 0n)).toBe('over');
    expect(bucketStatus(0n, 0n)).toBe('on track');
  });

  it('uncategorized and unknown-category payments count in Spending, not in a bucket', () => {
    const cats = new Map(CATS.map((c) => [c.id, c]));
    const t = monthTotals(
      [
        pay('10.00', NOV, { categoryId: null }),
        pay('5.00', NOV, { categoryId: 'gone' }),
        pay('7.00', NOV, { categoryId: 'income' }), // wrong type → uncategorized
        pay('3.00', NOV, { type: 'received', categoryId: null }),
        pay('4.00', NOV, { type: 'received', categoryId: 'refund' }),
      ],
      cats,
    );
    expect(t.uncategorizedSpent).toBe(2200n);
    expect(t.spending).toBe(2200n);
    expect(t.income).toBe(0n);
    expect(t.leftover).toBe(-2200n);
  });
});

describe('facts.rules F01–F11 at and around thresholds (TC-INS-01)', () => {
  it('F02 savings rate this and last month (income > 0 both months)', () => {
    const list = facts([
      salary('5000.00', NOV),
      pay('3800.00', NOV),
      salary('4000.00', OCT),
      pay('3280.00', OCT),
    ]);
    const f02 = get(list, 'F02')!;
    expect(f02.text).toBe(
      'Savings rate (leftover as a share of income) was 24% in November 2026, compared with 18% in October 2026',
    );
    expect(f02.display).toEqual(['24%', '18%']);
    expect(f02.names).toEqual(['November 2026', 'October 2026']);
    expect(get(facts([salary('5000.00', NOV), pay('1.00', OCT)]), 'F02')).toBeUndefined();
  });

  const history = [pay('400.00', OCT), pay('400.00', SEP)];

  it('F03: +25% and RM 50 shown exactly at the threshold, not below', () => {
    const at = get(facts([...history, pay('500.00', NOV)]), 'F03')!;
    expect(at.text).toBe(
      'Food is up from the average of recent months: RM 500.00 against RM 400.00 (25% more)',
    );
    expect(at.display).toEqual(['RM 500.00', 'RM 400.00', '25%']);
    expect(at.names).toContain('Food');
    expect(get(facts([...history, pay('499.99', NOV)]), 'F03')).toBeUndefined();
    // 25% down.
    expect(get(facts([...history, pay('300.00', NOV)]), 'F03')!.text).toContain(
      'Food is down from the average of recent months: RM 300.00 against RM 400.00 (25% less)',
    );
    expect(get(facts([...history, pay('300.01', NOV)]), 'F03')).toBeUndefined();
  });

  it('F03: the RM 50 minimum and the average (≥ 2 months with a counted payment)', () => {
    const small = [pay('100.00', OCT), pay('100.00', SEP)];
    expect(get(facts([...small, pay('149.99', NOV)]), 'F03')).toBeUndefined();
    expect(get(facts([...small, pay('150.00', NOV)]), 'F03')?.display).toEqual([
      'RM 150.00',
      'RM 100.00',
      '50%',
    ]);
    // Only one earlier month with payments → no average.
    expect(get(facts([pay('100.00', OCT), pay('900.00', NOV)]), 'F03')).toBeUndefined();
    // Months without payments are skipped: Oct + Aug make the average.
    const gap = facts([pay('100.00', OCT), pay('300.00', AUG), pay('400.00', NOV)]);
    expect(get(gap, 'F03')!.display).toEqual(['RM 400.00', 'RM 200.00', '100%']);
    // A month with only other payments counts as an average month with RM 0 here.
    const zeroMonth = facts([
      pay('200.00', OCT),
      pay('5.00', SEP, { categoryId: 'transport' }),
      pay('250.00', NOV),
    ]);
    expect(get(zeroMonth, 'F03')!.display).toEqual(['RM 250.00', 'RM 100.00', '150%']);
  });

  it('F03: at most the 3 largest changes by RM; categories with no history are skipped', () => {
    const list = facts([
      ...['food', 'groceries', 'transport', 'shopping'].flatMap((c) => [
        pay('100.00', OCT, { categoryId: c }),
        pay('100.00', SEP, { categoryId: c }),
      ]),
      pay('400.00', NOV, { categoryId: 'food' }),
      pay('300.00', NOV, { categoryId: 'groceries' }),
      pay('200.00', NOV, { categoryId: 'transport' }),
      pay('160.00', NOV, { categoryId: 'shopping' }),
      pay('999.00', NOV, { categoryId: 'bills' }),
    ]);
    const f03 = get(list, 'F03')!;
    expect(f03.names).toEqual(['November 2026', 'Food', 'Groceries', 'Transport']);
  });

  it('F03: Savings-bucket categories are not a spending change', () => {
    const list = facts([
      pay('100.00', OCT, { categoryId: 'savings' }),
      pay('100.00', SEP, { categoryId: 'savings' }),
      pay('900.00', NOV, { categoryId: 'savings' }),
    ]);
    expect(get(list, 'F03')).toBeUndefined();
  });

  it('F04 / TC-INS-02: top 3 businesses by Spent; persons are left out', () => {
    const p = (amount: string, key: string, cls: FactPayment['counterpartyClass'] = 'business') =>
      pay(amount, NOV, {
        counterpartyKey: key,
        counterpartyName: key.toUpperCase(),
        counterpartyClass: cls,
      });
    const list = facts([
      p('900.00', 'ali bin abu', 'person'),
      p('800.00', 'someone', 'unknown'),
      p('100.00', 'grabfood'),
      p('120.00', 'grabfood'),
      p('50.00', 'zus'),
      p('60.00', 'jaya'),
      p('10.00', 'tealive'),
    ]);
    const f04 = get(list, 'F04')!;
    expect(f04.text).toBe(
      'Top shops by spending: GRABFOOD RM 220.00 (2 payments); JAYA RM 60.00 (1 payment); ZUS RM 50.00 (1 payment)',
    );
    expect(f04.names).toEqual(['November 2026', 'GRABFOOD', 'JAYA', 'ZUS']);
    expect(f04.display).toEqual(['RM 220.00', '2', 'RM 60.00', '1', 'RM 50.00']);
    expect(JSON.stringify(list)).not.toContain('ALI BIN ABU');
    expect(get(facts([p('5.00', 'x', 'person')]), 'F04')).toBeUndefined();
  });

  it('F04 / F05 / F06: money moved to savings is not shop spending', () => {
    const asnb = (amount: string, at: string) =>
      pay(amount, at, {
        counterpartyKey: 'asnb',
        counterpartyName: 'ASNB',
        categoryId: 'savings',
      });
    const list = facts([
      asnb('500.00', NOV),
      asnb('500.00', OCT),
      asnb('500.00', SEP),
      ...Array.from({ length: 8 }, () => asnb('10.00', NOV)),
      pay('20.00', NOV, { counterpartyKey: 'zus', counterpartyName: 'ZUS' }),
    ]);
    expect(get(list, 'F04')!.text).toBe('Top shops by spending: ZUS RM 20.00 (1 payment)');
    expect(get(list, 'F05')).toBeUndefined();
    expect(get(list, 'F06')).toBeUndefined();
    expect(JSON.stringify(list)).not.toContain('ASNB');
  });

  it('F05: ≥ 8 Spent payments each under RM 30 (8 shown, 7 not, one at RM 30 not)', () => {
    const many = (n: number, amount = '29.99', last = amount) =>
      Array.from({ length: n }, (_, i) =>
        pay(i === n - 1 ? last : amount, NOV, {
          counterpartyKey: 'zus',
          counterpartyName: 'ZUS Coffee',
        }),
      );
    const f05 = get(facts(many(8)), 'F05')!;
    expect(f05.text).toBe(
      'ZUS Coffee had 8 small payments, each under RM 30.00, totalling RM 239.92',
    );
    expect(f05.display).toEqual(['8', 'RM 30.00', 'RM 239.92']);
    expect(get(facts(many(7)), 'F05')).toBeUndefined();
    expect(get(facts(many(8, '5.00', '30.00')), 'F05')).toBeUndefined();
    const persons = Array.from({ length: 9 }, () =>
      pay('5.00', NOV, { counterpartyKey: 'stall', counterpartyClass: 'person' }),
    );
    expect(get(facts(persons), 'F05')).toBeUndefined();
  });

  it('F06: same key in each of the last 3 months within ±5% (exactly 5% shown)', () => {
    const r = (amount: string, at: string) =>
      pay(amount, at, { counterpartyKey: 'tnb', counterpartyName: 'TNB', categoryId: 'bills' });
    const ok = get(facts([r('100.00', NOV), r('105.00', OCT), r('95.00', SEP)]), 'F06')!;
    expect(ok.text).toBe(
      'Probable subscriptions or bills, about the same amount in each of the last three months: TNB RM 100.00',
    );
    expect(ok.display).toEqual(['RM 100.00']);
    expect(
      get(facts([r('100.00', NOV), r('105.01', OCT), r('95.00', SEP)]), 'F06'),
    ).toBeUndefined();
    expect(
      get(facts([r('100.00', NOV), r('100.00', OCT), r('94.99', SEP)]), 'F06'),
    ).toBeUndefined();
    expect(
      get(facts([r('100.00', NOV), r('100.00', OCT), r('100.00', AUG)]), 'F06'),
    ).toBeUndefined();
  });

  it('F07: weekend share of Spending (MYT Saturday and Sunday)', () => {
    // 2026-11-07 is a Saturday in MYT; 2026-11-07T17:00Z is already Sunday 01:00 MYT.
    const list = facts([
      pay('100.00', '2026-11-07T04:00:00.000Z'),
      pay('50.00', '2026-11-08T15:59:00.000Z'),
      pay('250.00', '2026-11-08T16:00:00.000Z'), // Monday 00:00 MYT
      pay('600.00', NOV, { categoryId: 'savings' }), // moved to savings: not spending
    ]);
    expect(get(list, 'F07')).toMatchObject({
      text: '38% of spending (RM 150.00) was on Saturdays and Sundays',
      display: ['38%', 'RM 150.00'],
    });
    expect(get(facts([salary('10.00', NOV)]), 'F07')).toBeUndefined();
  });

  it('F08: largest Spent payment; counterparty named only for a business', () => {
    const list = facts([
      pay('40.00', NOV, { counterpartyName: 'Jaya Grocer', categoryId: 'groceries' }),
      pay('80.00', NOV, { counterpartyName: 'Mydin', categoryId: null }),
    ]);
    expect(get(list, 'F08')).toMatchObject({
      text: 'The largest payment was RM 80.00 at Mydin (Uncategorized)',
      display: ['RM 80.00'],
      names: ['November 2026', 'Mydin', 'Uncategorized'],
    });
    const person = facts([
      pay('300.00', NOV, {
        counterpartyName: 'ALI BIN ABU',
        counterpartyClass: 'person',
        categoryId: 'other',
      }),
    ]);
    expect(get(person, 'F08')!.text).toBe('The largest payment was RM 300.00 (Other)');
  });

  it('F09: count and total of uncategorized payments', () => {
    const list = facts([
      pay('10.00', NOV, { categoryId: null }),
      pay('2.50', NOV, { type: 'received', categoryId: null }),
      pay('99.00', NOV),
    ]);
    expect(get(list, 'F09')).toMatchObject({
      text: '2 payments have no category yet, totalling RM 12.50',
      display: ['2', 'RM 12.50'],
    });
    expect(get(facts([pay('1.00', NOV, { categoryId: null })]), 'F09')!.text).toBe(
      '1 payment has no category yet, totalling RM 1.00',
    );
    expect(get(facts([pay('1.00', NOV)]), 'F09')).toBeUndefined();
  });

  it('F10: rank in each group (Total), only when ranked', () => {
    const list = facts([pay('1.00', NOV)], {
      ranks: [
        { groupId: 'g2', groupName: 'Office Lunch', rank: 3, memberCount: 6 },
        { groupId: 'g1', groupName: 'Family', rank: 1, memberCount: 4 },
        { groupId: 'g3', groupName: 'Gym', rank: null, memberCount: 5 },
      ],
    });
    expect(get(list, 'F10')).toMatchObject({
      text: 'Group leaderboard (Total): rank 1 of 4 in Family; rank 3 of 6 in Office Lunch',
      display: ['1', '4', '3', '6'],
      names: ['November 2026', 'Family', 'Office Lunch'],
    });
    expect(
      get(
        facts([pay('1.00', NOV)], {
          ranks: [{ groupId: 'g', groupName: 'G', rank: null, memberCount: 2 }],
        }),
        'F10',
      ),
    ).toBeUndefined();
  });

  it('F11: income vs average, ±15% shown exactly at the threshold', () => {
    const hist = [salary('4000.00', OCT), salary('4000.00', SEP)];
    expect(get(facts([...hist, salary('4600.00', NOV)]), 'F11')).toMatchObject({
      text: 'Income is up from the average of recent months: RM 4,600.00 against RM 4,000.00 (15% more)',
      display: ['RM 4,600.00', 'RM 4,000.00', '15%'],
    });
    expect(get(facts([...hist, salary('4599.99', NOV)]), 'F11')).toBeUndefined();
    expect(get(facts([...hist, salary('3400.00', NOV)]), 'F11')!.text).toContain('(15% less)');
    expect(get(facts([...hist, salary('3400.01', NOV)]), 'F11')).toBeUndefined();
    expect(get(facts([salary('4000.00', OCT), salary('9000.00', NOV)]), 'F11')).toBeUndefined();
    expect(
      get(facts([pay('1.00', OCT), pay('1.00', SEP), salary('10.00', NOV)]), 'F11'),
    ).toBeUndefined();
  });

  it('facts come in priority order; window starts 3 months back', () => {
    const list = facts([
      salary('5000.00', NOV),
      pay('100.00', NOV, { categoryId: null }),
      salary('5000.00', OCT),
    ]);
    expect(list.map((f) => f.id)).toEqual(['F01', 'F02', 'F04', 'F08', 'F07', 'F09']);
    expect(list.map((f) => f.priority)).toEqual([1, 3, 5, 8, 10, 11]);
    expect(factsWindowStart('2026-02')).toBe('2025-11');
  });
});
