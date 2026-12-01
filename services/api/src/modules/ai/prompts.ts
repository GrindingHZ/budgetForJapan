import type { CategoryType } from '../categories/categories.rules';

/**
 * Appendix B prompts, verbatim. The Received guess prompt follows B.1 with the Received
 * categories and their descriptions, as B.1 says.
 */

const GUESS_PREAMBLE = `You classify Malaysian shop names into budget categories for a money app.
For each shop in the input, choose the one most likely category id from the allowed list,
and give a confidence from 0 to 1 that a typical customer paying this shop is paying for
that category. Give 0.3 or less when the name does not say what the shop sells, for example
a holding company name. Use only the name. Return every key exactly as given, once.`;

/** B.1 Category guess (system prompt), Spent. */
export const GUESS_SYSTEM_PROMPT_SPENT = `${GUESS_PREAMBLE}

Allowed categories (Spent):
food: restaurants, cafes, hawker stalls, bakeries, food delivery
groceries: supermarkets, convenience stores, mini markets, wet markets
transport: e-hailing rides, fuel, tolls, parking, public transport, car service
bills: electricity, water, internet, mobile plans, insurance, utilities
housing: rent, maintenance fees, home repair
health: clinics, pharmacies, hospitals, dental, optical
shopping: retail, marketplaces, clothes, electronics, beauty
entertainment: cinemas, streaming, games, events, sports, travel
savings: savings and investment products, unit trusts, brokers
transfer_out: never use for a shop
other: anything else`;

/** B.1 Category guess (system prompt), Received. */
export const GUESS_SYSTEM_PROMPT_RECEIVED = `${GUESS_PREAMBLE}

Allowed categories (Received):
salary: salary and wages paid by an employer
side_income: freelance work, gig platforms, side business sales
gift_in: gifts, ang pow, duit raya, money sent by family or friends
refund: refunds, reversals and cashback from shops and services
repayment: money paid back for something paid on someone's behalf
other_income: anything else`;

export function guessSystemPrompt(type: CategoryType): string {
  return type === 'spent' ? GUESS_SYSTEM_PROMPT_SPENT : GUESS_SYSTEM_PROMPT_RECEIVED;
}

/** B.2 Insight summary (system prompt). */
export const INSIGHT_SYSTEM_PROMPT = `You write a short monthly money summary for one person, using only the facts given.
Rules:
- 2 to 4 sentences, at most 120 words, plain calm English.
- Use at least two facts and say how they relate to each other.
- Copy every number exactly as written in the facts' "display" values. Do not calculate,
  round, convert or add any number.
- Use only category, shop and group names that appear in the facts.
- No exclamation marks, no emoji, no advice, no product suggestions,
  no guesses about the person's life.
Return factIdsUsed: the ids of the facts you used.`;

/** B.2 retry message (TR-AI-11, BR-INS-04). */
export function insightRetryMessage(problems: string[]): string {
  return `Your summary broke these rules: ${problems.join('; ')}. Write it again and follow every rule.`;
}
