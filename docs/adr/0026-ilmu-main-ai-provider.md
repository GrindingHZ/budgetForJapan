# 0026. ILMU as the main AI provider, Claude as the fallback

- Status: Accepted
- Date: 6 Dec 2026
- Deciders: product owner
- Changes: 0015 (a second provider behind the same two interfaces), 0024 (who reads the text)

## Context

Both AI jobs ran on Anthropic: `claude-haiku-5-5` reads payment notifications and
`claude-opus-5-5` writes the monthly summary. ILMU (YTL AI Labs) hosts models in Malaysia, prices
them in ringgit, and offers an endpoint that accepts Anthropic's Messages format at
`https://api.ilmu.ai/anthropic`.

## Decision

`ILMU_API_KEY` makes ILMU the main provider. With `ANTHROPIC_API_KEY` set as well, Claude answers
whatever ILMU does not. With one key, that provider works alone. With neither, nothing changes:
no capture extractor and the fake insight writer.

| Job                | ILMU model           | Claude fallback    |
| ------------------ | -------------------- | ------------------ |
| Read notifications | `ilmu-glm-5.3-flash` | `claude-haiku-5-5` |
| Monthly summary    | `ilmu-glm-5.3`       | `claude-opus-5-5`  |

### What differs on ILMU's endpoint

Found by calling it on 6 Dec 2026. `ilmu-*.ts` in `services/api/src/modules/ai` handles each one.

- `output_config.format` is ignored, with no error. The prompt states the JSON shape, and the
  reply is checked with the same zod schema the Claude reader uses. A reply in another shape, or
  one that does not answer every notification exactly once, counts as no answer.
- There are no Message Batches (404). A batch of summaries is direct requests, 3 at a time.
- Request and response text is kept for 30 days unless the request carries
  `X-ILMU-No-Capture: true`. The client sends it on every request, because the app tells people
  the text is not stored.
- A 429 can mean a rate limit or an empty balance (`x-ilmu-error-code:
billing.token_quota_exhausted`). Both end as no answer, so the fallback takes over.

### Fallback rules

- **Reading notifications.** ILMU gets 12 s. If it has no answer (error, timeout, wrong shape),
  Claude reads the same notifications in what is left of the 25 s limit; the phone gives up at
  30 s. With a fallback, more than 10 notifications go as two side-by-side requests of 10, so
  each one leaves Claude enough time. A request neither provider answered is left out, and the
  phone asks for those notifications again later.
- **Monthly summary.** ILMU writes the batch; Claude's Message Batch writes the requests ILMU
  did not answer. The second try after a summary fails the checks goes to Claude first, because
  it is the last try before the template summary.
- Every switch logs `ai_fallback` with the purpose and the number of items, next to the usual
  `ai_call` lines.

### The test behind the model choice

Made-up data, run through the app's own prompts and checks on 6 Dec 2026.

Reading: 36 notifications (payments, transfers, promotions, reversals, pending and failed
payments), 162 graded fields per run, two runs each.

| Model                | Run 1   | Run 2   | Time for 18 | Notes                                                    |
| -------------------- | ------- | ------- | ----------- | -------------------------------------------------------- |
| `ilmu-glm-5.3`       | 162/162 | 162/162 | 13 to 17 s  |                                                          |
| `ilmu-glm-5.3-flash` | 162/162 | 159/162 | 10 to 14 s  | one transfer to the user's own account missed            |
| `claude-haiku-5-5`   | 160/162 | 161/162 | 11 to 12 s  | the same transfer missed in both runs                    |
| `ilmu-v3.1`          | 151/162 | 155/162 | 5 to 8 s    | reads cashback as not a payment; category errors         |
| `ilmu-mini-v3.3`     | 72/162  | 149/162 | 4 to 5 s    | one reply was not JSON; reads a pending transfer as paid |

Summaries: 3 fact sets, two runs. `ilmu-glm-5.3`, `ilmu-glm-5.3-flash` and `claude-opus-5-5`
passed `validateSummary` on all of them and read alike. `ilmu-v3.1` and `ilmu-mini-v3.3` also
passed, but wrote short summaries and made claims the facts do not support ("needs surpassed the
target by 113%" for 113% of the target).

`ilmu-glm-5.3-flash` reads notifications because it matched Claude Haiku at the same speed and
about a tenth of `ilmu-glm-5.3`'s price (RM 0.55 in and RM 1.85 out per million tokens, against
RM 5.15 and RM 16.05). `ilmu-glm-5.3` writes summaries: one request per user per month, where
the price difference is small.

## Consequences

- The app's privacy and consent text names ILMU and Anthropic. Do not set `ILMU_API_KEY` in
  production before the app version with that text is released.
- Two providers can now receive the masked notification text and the facts list.
- The reading test is small. Watch the `unparsed` share of ILMU `ai_call` lines and the
  `ai_fallback` count after turning it on.
- The model ids are constants in `app-config.ts`, next to Claude's.
