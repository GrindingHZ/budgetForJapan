# 0025. Learned notification templates

- Status: Accepted
- Date: 5 Dec 2026
- Deciders: product owner
- Changes: 0024 (the AI no longer reads every notification; the server keeps masked skeletons)

## Context

Under ADR 0024, any text with an RM amount becomes a waiting card and goes to the AI. Giveaways and
cashback offers have amounts too, so they show up as cards, and every user's copy of the same
promotion costs one AI call. The hand-written rules also miss real formats ("You have paid RM4.23
for …", "…: RM20.15 has been deducted from your TNG eWallet"). At 1,000 users that is thousands of
calls a day, most of them for wording already read for someone else.

## Decision

### Skeletons

A notification's skeleton is its title and text, each with whitespace collapsed, braces turned into
parentheses, lower-cased, the counterparty replaced by `{CP}`, every amount (`RM 4.23`, `MYR5`,
`42.00 MYR`) by `{AMT}` and every other digit run by `{N}`. The holder's names are already `[ME]`.
A template is `(app, title skeleton, text skeleton)` plus a verdict. Its id is
`sha256("v1\n" + app + "\n" + title + "\n" + body)`. A template reads a notification by turning
each skeleton into an anchored, case-insensitive regex (`{CP}` → `(.+?)`, `{AMT}` → the amount
pattern, `{N}` → `\d+`). The code builds the regex from a labelled example; the AI never writes one.

The reference is `services/api/src/modules/capture/skeleton.ts`. The phone has a Dart port. Both
are tested against `packages/api-contract/fixtures/skeleton-vectors.json`.

### Server

- `capture_templates`: `id`, `app`, `title`, `body`, `is_payment`, `type`, `counterparty_kind`,
  `category_id`, `amount_index` (which `{AMT}` is the payment: amounts of the text first, then of
  the title), `status` (`candidate` / `trusted` / `rejected`), timestamps.
  A spending template whose wording has a counterparty (`you have paid {AMT} to {CP}.`) keeps no
  `category_id`: the wording is shared by every shop, so the category comes from the phone's own
  suggestions for that shop. Templates without a counterparty, and received ones, keep the AI's
  category.
  `capture_template_seen (template_id, voter_hash)` and
  `capture_template_votes (template_id, voter_hash, is_payment)`. Voters are the crowd HMAC of the
  user id (BR-CRD-03). `capture_channel_stats (app, channel, payments, non_payments)`.
  `ai_usage (scope, day, count)`.
- `POST /v1/capture/extract` (request items gain an optional `channel`). For each item the server
  first matches the app's candidate and trusted templates. A hit answers from the template with
  `source: "template"` and no AI call. A miss goes to the AI (`source: "ai"`). From an AI answer
  the server stores a candidate when the counterparty (if any) occurs in the text and, for a
  payment, the amount is found. Each answer carries `templateId` (null when none was stored).
  The user's distinct-voter mark is added to `seen` on every hit or creation.
- Promotion: a candidate becomes `trusted` once 3 distinct voters have seen it. A template becomes
  `rejected` when 3 or more votes disagree with its verdict and they outnumber the votes that
  agree. A rejected template is not used to answer, and the AI reads that wording again without
  storing a new template.
- `GET /v1/capture/templates?since=<ISO time>` returns trusted and rejected templates changed after
  `since`, the promotion channels, and `serverTime` for the next call. Only trusted templates ever
  leave the server.
- `POST /v1/capture/feedback` `{items: [{templateId, isPayment}]}` (up to 50): the user saved the
  card (true) or swiped "Not a payment" (false). The latest vote of a voter counts.
- A channel is a promotion channel when its stats show 5 or more non-payment templates and no
  payment template.
- Quota: AI-read notifications per voter per day (default 50) and in total per day (default 20,000).
  Over quota, the item gets no answer, so the phone retries later. Template hits do not count.
- Candidates nobody has seen for 30 days are deleted by the daily cleanup.
- Account deletion removes the user's seen marks and votes.
- The prompt is shorter: it relies on the structured-output schema for enums and nulls, asks for
  the counterparty exactly as written, and no longer asks for a currency (the response still has
  one: `MYR` when there is an amount).

### Phone

The capture engine stays offline. For each queued notification, in order:

1. App not ticked in Payment apps: skipped (as before).
2. A trusted template matches: a payment template makes a card from the template (format known,
   AI reading done, no AI call). A non-payment template skips it as "Not a payment".
3. A strict app rule matches: a card as before.
4. The notification's channel is a promotion channel: skipped as "Not a payment".
5. The catch-all finds an amount: a card with format unknown.
6. No amount: skipped (as before).

Cards from steps 3 and 5 go to the AI as before, now with the channel. A card with format unknown
stays hidden while its AI reading is pending, for at most 10 minutes. After that it shows with an
"Unchecked" caption. When the AI says it is not a payment (confidence 0.8 or more), a format-unknown
card is dropped as "Not a payment". A known-format card keeps the current hint. Saving or dropping a
card that has a template id queues feedback. The phone fetches templates when the AI reading task
runs and when the app starts. The native queue now records the notification's channel id.

## Consequences

- AI calls follow new wordings, not users times notifications. A promotion sent to everyone costs
  one call.
- The server now stores masked skeletons of notifications it has read. A skeleton has no amounts,
  digits, counterparty or holder name. Other text, for example a third person's name that the AI
  did not mark as the counterparty, can remain in a candidate. Candidates never leave the server
  and expire after 30 days unless 3 different users saw the same skeleton.
- A wrong trusted template can hide real payments until 3 users disagree. The notification log
  still lists every skipped notification.
- Local database schema version 4. Native capture queue version 2.
