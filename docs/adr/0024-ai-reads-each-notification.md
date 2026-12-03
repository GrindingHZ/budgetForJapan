# 0024. AI reads each captured notification

- Status: Accepted
- Date: 3 Dec 2026
- Deciders: product owner

## Context

Regex rules decided everything about a captured notification. The AI only guessed a category from
a business's cleaned name (ADR 0012, BR-AIG). The rules miss formats they were not written for, and
they get the holder's own side wrong, for example "RM 0.10 received from TANING MARIO for ZEIN
HENSON" on Touch 'n Go. A person counterparty also never got an AI category. The owner chose to
let one AI call read the whole notification, and accepted that the notification text leaves the
phone while signed in.

## Decision

- `POST /v1/capture/extract` takes up to 20 notifications (`{id, app, title, text, postedAt}`) and
  returns per id: `isPayment`, `type`, `amountSen`, `currency`, `counterparty`, `counterpartyKind`
  (business / person / own_account / unknown), `categoryId` and `confidence`. It makes one
  Claude Haiku call (`claude-haiku-5-5`, low effort, structured output with enums and a union on
  `type`, 25 s). The server stores and logs no text. Without `ANTHROPIC_API_KEY`, or when the AI
  gives no answer, it returns 503 `AI_UNAVAILABLE`. The rate limit is 30 per minute per user.
- Privacy: only notifications captured while signed in are sent, and only while signed in with
  consent. Before sending, the phone replaces each My accounts name and the profile name (as
  written, reversed, and last name first) with `[ME]`. The consent screen and the privacy notice
  say this.
- Timing: the headless capture engine stays offline (TR-CAP-02). After it saves a card it enqueues
  a one-off workmanager task with a network constraint, expedited from Android 12. The task
  restores the session and sends every card without a reading. The app runs the same step on
  start, resume and sign-in.
- Merge: the regex amount stays, and a different AI amount shows as a hint. Type, name and kind
  come from the AI at confidence 0.5 or more, but the user's shop/person setting still wins.
  own_account means an own transfer. An edited card only stores the reading.
- Category: the card's AI category ranks below personal memory and above the crowd. When it is
  picked, the caption is "Suggested by AI", and an AI pick alone does not make a card sure, so it
  is never saved without the user. This supersedes the "never picked" part of ADR 0012.
- Fallback: when the user is signed out or offline, or the AI fails, the card is exactly what the
  regex rules, the classifier and the crowd lookup make. A failed try is retried up to 5 times
  (1, 5, 15, 60 min).
- Removed: the per-shop category guess, its `ai_category_cache` table, the `ai` field of the
  lookup answer, and the phone's cached AI answers. The crowd lookup and the insight writer stay.

## Consequences

- Waiting-card text, with the holder's names masked, now reaches BoLui's server and Anthropic.
  Other people's names in it (counterparties) are sent as written.
- Measured: one notification p50 1.4 s; five in one call p50 2.1 s. That is cents per thousand
  notifications on Haiku.
- The local database is schema version 3: the `pending_payments` AI columns and
  `suggestion_cache` without AI columns. Cards that waited before the update are never sent.
- Consent is not asked again. The server treats any consent version as consent, so users who
  agreed before this change see the new text only in the privacy notice.
- The app must be on a build that sends masked text before the API key is set in production. An
  older app never calls the endpoint.
