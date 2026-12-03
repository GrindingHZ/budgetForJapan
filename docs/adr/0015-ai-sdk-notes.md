# 0015. AI SDK usage notes and insight fact interpretations

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: backend lead

## Context

Spec 14 describes the Claude calls (category guess, insight summary, Message Batches, retry with
refusal fallback) and spec 9.1 the insight facts. Building P4/P7 against `@anthropic-ai/sdk`
1.14.0 (zod 4) showed where the SDK needs a specific shape and where 9.1 leaves room. Every
parameter named in spec 14 exists in this SDK version; nothing had to be replaced.

## Decision

SDK (only `services/api/src/modules/ai/anthropic-*.ts` import it):

- One client, `new Anthropic({ apiKey, maxRetries: 2 })`, made only when `AI_PROVIDER=anthropic`.
- No `temperature`, `top_p`, `top_k` and no `thinking` parameter (adaptive is the default; Opus
  5.5 rejects disabled thinking). `output_config.effort` is always set explicitly: `low` for the
  guess, `medium` for insights (Opus 5.5 and Haiku 5.5 default to `medium`).
- Category guess: `client.messages.parse` with `zodOutputFormat(schema)` from
  `@anthropic-ai/sdk/helpers/zod`, `max_tokens` 2048, `stop_reason === 'refusal'` checked before
  `parsed_output`. The 8 s limit (TR-AI-06) is passed as `timeout` **and** as
  `signal: AbortSignal.timeout(8000)`, so the SDK's two retries cannot stretch one lookup past
  8 s. Haiku 5.5 has no server-side refusal fallback; a refusal is "no answer".
- Message Batch (TR-AI-10): batch params cannot carry the auto-parsing helper, so each request
  sends `output_config.format = {type: 'json_schema', schema}` taken from the same
  `zodOutputFormat`, and each succeeded result's text block is parsed with that format's
  `parse()`. Results are keyed by `custom_id`. Batch params never include `fallbacks`.
  The poll interval is injectable (`AI_BATCH_POLL_MS`, default 5 min); three failed polls in a
  row give up the batch (every user then gets the direct retry).
- Direct retry (TR-AI-11): server-side fallback lives on the beta surface, so the retry uses
  `client.beta.messages.parse` with `betas: ['server-side-fallback-2026-07-01']`,
  `fallbacks: 'default'` and `betaZodOutputFormat`. The problems list is sent as a second user
  message (B.2 retry text); the rejected answer is not echoed back, because it may hold a name
  that must not be sent.
- Errors map to "no answer", most specific first: `RateLimitError`, then
  `APIConnectionTimeoutError` / `APIUserAbortError` (our deadline), then `APIConnectionError`
  (a subclass of `APIError` in the TypeScript SDK), then `APIError`.
- `custom_id` is `insight_<userId>_<YYYYMM>`: TR-AI-10 wrote `insight:<userId>:<YYYY-MM>`, but the
  Batch API only accepts `^[a-zA-Z0-9_-]{1,64}$` and rejected the colons. It is batch metadata, not
  model input; the TC-INS-08 snapshot covers the request params, which hold only the month
  label and the facts.

Insight facts (spec 9.1), where the text allowed more than one reading:

- "Average" months are the 3 months before with at least one counted payment of any type; a
  month in that set with no spend in a category counts as RM 0 for it. F03 skips a category
  with no history (average RM 0), since a percentage change does not exist.
- F05 and F06 name only business counterparties (BR-INS-02: no person names in facts). F06
  compares monthly totals per key: each of the 2 months before is within ±5% of this month.
- F03–F08 use Spending (BR-BUD-06), so Savings-bucket payments (an ASNB transfer) are left
  out; F01 reports them as "moved to savings". Own transfers are not counted at all. F09 counts
  uncategorized Spent and Received payments.
- Fact texts contain no number that is not in `display` (for example "the average of recent
  months", not "3-month average"), so a summary copying a fact text still validates.
- The guess cache stores every valid answer, including ones below 0.5 (no chip, but not asked
  again); keys missing from the answer are not cached (TR-AI-08). The Received guess prompt
  follows B.1 with descriptions we wrote for the six Received categories.
- The monthly job never replaces a stored insight (BR-INS-06, TC-INS-06); the dev endpoint
  `POST /v1/dev/insights/{month}/generate` does, for the caller only.

## Consequences

- Swapping the model ids or the SDK version touches only the `ai` module and this note.
- One lookup costs at most 8 s of wall time; a slow AI shows as a missing chip, never an error.
- The validator, the facts screen and the AI request share one formatter, so a number the AI
  copies from `display` always matches.
