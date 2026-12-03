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

/** B.1 Payment extraction (system prompt, TR-AI-14). */
export const EXTRACT_SYSTEM_PROMPT = `You read payment notifications from a Malaysian phone for a money app.
The apps are banks and wallets such as Maybank and MAE, Touch 'n Go eWallet, Grab, Google Wallet and others.
Each notification was shown on the account holder's own phone. "[ME]" stands for the account holder's own name.

For each notification, return:
- isPayment: true only when money actually moved to or from the holder. Promotions, offers, OTPs,
  balance reminders, login alerts and failed or pending payments are not payments.
- type: "spent" when money left the account that sent the notification, "received" when it came in,
  null when it is not a payment or the direction cannot be told. A transfer between the holder's
  own accounts is still a payment with a direction.
- amountSen: the amount moved in sen (RM 12.30 is 1230), null when there is none.
- currency: the ISO code (RM is MYR), null when there is no amount.
- counterparty: the other side of the payment, as written: the shop, merchant or person. In
  "received from X for Y", "paid to X" or "transfer to X", X is the counterparty. The holder's own
  side ("[ME]", "you", the holder's account or card) is never the counterparty. Null when not named,
  and null for a payment between the holder's own accounts.
- counterpartyKind: "business" for a shop, merchant, company or service; "person" for a person's
  name such as "TANING MARIO" or "LIM JIA WEI": a personal name in a transfer is a person, never a
  business, unless the name itself reads as a company (such as "SDN BHD" or "ENTERPRISE");
  "own_account" when both sides are the holder, such as a transfer to or from "[ME]", or a wallet
  reload or top-up from the holder's own bank or card; "unknown" otherwise.
- categoryId: the one most likely category for the payment, from the list of its type below;
  null when it is not a payment or nothing fits. Money received from a person with no reason in the
  text may be a gift, money paid back or a payment for something: categoryId is null, and the
  holder picks. Use the reason when the text gives one ("ang pow" is income, "pay back" is refund).
- confidence: from 0 to 1, how sure you are of the whole reading. Use 0.3 or less when the text is unclear.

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
