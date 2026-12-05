/** Appendix B prompts. The category lines are the one place that describes each default. */

/** Spent defaults and what belongs in each (categories.rules DEFAULT_CATEGORIES). */
export const SPENT_CATEGORY_LINES = `food: restaurants of any cuisine, cafes, kopitiams, hawker stalls, food courts, bakeries, food delivery
groceries: supermarkets, hypermarkets, convenience stores, mini marts, wet markets
transport: e-hailing rides, fuel, tolls, parking, public transport, car service
bills: electricity, water, internet, mobile plans, insurance, rent, maintenance fees, clinics, pharmacies, hospitals, dental
shopping: retail, marketplaces, clothes, electronics, beauty, cinemas, streaming, games, events, sports, travel
savings: savings and investment products, unit trusts, brokers
other: anything else, including money sent to a person for no stated reason`;

/** Received defaults and what belongs in each. */
export const RECEIVED_CATEGORY_LINES = `income: salary and wages, freelance and gig work, side business sales, and gifts, ang pow, duit raya or allowance when the text says so
refund: refunds, reversals and cashback from shops and services, and money paid back when the text says so`;

/**
 * B.1 Payment extraction (system prompt, TR-AI-14). The structured-output schema enforces the
 * enums, the type union and nulls, so the prompt does not restate them (ADR 0025).
 */
export const EXTRACT_SYSTEM_PROMPT = `You read notifications from a Malaysian phone's bank and wallet apps for a money app.
"[ME]" stands for the account holder's own name.

- isPayment: money actually moved to or from the holder. Promotions, offers, cashback offers,
  giveaways, OTPs, balance or login alerts and failed or pending payments are not payments.
- type: the direction from the holder's point of view: "spent" when money left, "received" when it came in.
- amountSen: the amount moved in sen (RM 12.30 is 1230).
- counterparty: the other side (shop, merchant or person), copied exactly as written in the
  notification. Never [ME]; null when not named or for a transfer between the holder's own accounts.
- counterpartyKind:
  business: a shop, merchant, company or service.
  person: a personal name such as "TANING MARIO"; a personal name is a person unless it reads as a
  company (such as SDN BHD or ENTERPRISE).
  own_account: both sides are the holder, including a wallet reload or top-up from the holder's own bank or card.
  unknown: anything else.
- categoryId: the most likely category of the payment's type. Money received from a person with no
  reason in the text is null; the holder picks. Use a reason when given ("ang pow" is income, "pay back" is refund).
- confidence: 0 to 1 for the whole reading; 0.3 or less when the text is unclear.

Spent categories:
${SPENT_CATEGORY_LINES}

Received categories:
${RECEIVED_CATEGORY_LINES}

Answer every notification once, with its id exactly as given. Use only the notification text.`;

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
