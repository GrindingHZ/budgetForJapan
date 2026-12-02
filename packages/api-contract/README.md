# @bolui/api-contract

`openapi.json` is the REST contract between the BoLui Android app and the API (spec 13.3–13.4,
TR-API-00). It is **generated** from the NestJS controllers and DTOs in `services/api` and committed.
Never edit it by hand.

## Regenerate

```sh
cd services/api
npm ci
npm run openapi          # writes packages/api-contract/openapi.json (alias: npm run openapi:generate)
npm run openapi:check    # CI drift check: fails if the committed file differs
```

Generation boots the Nest app without a database, so it needs no Docker. Output is deterministic:
keys are sorted recursively and the file ends with a newline.

## Conventions the app relies on

- Base path `/v1` (health is `/health`). JSON in camelCase. Timestamps ISO-8601 UTC with `Z`.
- Money is a string with exactly 2 decimals (`"12.50"`), never a number.
- Every app request sends `X-App-Version: <versionCode>` and `X-App-Env: <ENV_NAME>`
  (426 `UPGRADE_REQUIRED` / 400 `WRONG_ENVIRONMENT`, TR-NET-08).
- Auth: `Authorization: Bearer <Clerk session token>` on every non-public route.
- Errors: `{"error": {"code", "message", "details"}}` with the codes in schema `ErrorCode`.
  Map codes, never messages.
- Lists: `{items, nextCursor}`; `nextCursor` is null at the end (the notification inbox differs, below).

## Sync (spec 12.6 / 13.6)

- `POST /v1/sync/push` `{deviceId, changes[≤200]}` → `{results[]}`, one per change, same order.
  `status` is `applied` (delete the outbox row), `stale` (overwrite the local row with `record`)
  or `rejected` (keep the row, show `error.code` in Sync issues). Body limit 5 MB, 30 pushes/min.
- Change `id`: UUID for `payment` and `my_account`; slug or UUID for `category`; `"plan"` for
  `plan_targets`; the counterparty key for `counterparty_override`. `data` is the entity's
  `*SyncDataDto`; `op: "delete"` sends no data.
- `GET /v1/sync/pull?since=<cursor>&limit=≤500` → `{changes, nextCursor, hasMore, fullResync}`.
  Repeat with `nextCursor` while `hasMore`. **The cursor is opaque: store it as a string.** It is
  usually the last `changeSeq` (`"1234"`), but during a re-pull after old tombstones were purged
  it can look like `"1234.5678"`.
- `fullResync: true` means the cursor is older than the 90-day tombstone window (TR-SYN-06):
  drop the cursor and pull again from the start (no `since`), then reconcile local synced rows.
- Sync needs consent first (`PATCH /v1/me {consentVersion}`), else 403 `CONSENT_REQUIRED`.

## Suggestions lookup (spec 5.5–5.6, BR-CRD-02, BR-AIG-01..05)

- `POST /v1/suggestions/lookup` `{items: [{key, type}]}` with 1–50 items → `{results[]}`, one per
  distinct `key` + `type`, in request order. Send **business keys only** (BR-KEY-03); the server
  cannot know the class and trusts the app. `key` is the counterparty key (BR-KEY-01: lower case,
  single spaces, no punctuation but `&`, ≤ 120 chars); anything else is 400 `VALIDATION_FAILED`.
  Needs consent (403 `CONSENT_REQUIRED`).
- `crowd` is `null` until someone voted. Otherwise `{pickedCanonicalId, voters, chips[]}`:
  `pickedCanonicalId` is set with ≥ 5 voters and a top share ≥ 70% ("Most people pick this");
  `chips` are the other canonical ids with share ≥ 30% (`share` = votes / voters, display only).
- `ai` is `{canonicalId, confidence}` only when the crowd picked nothing and the AI answered with
  confidence ≥ 0.5; otherwise `null`. It is always a "Suggested" chip, never picked. AI failures
  and timeouts (8 s) give `ai: null` with HTTP 200. Answers are cached on the server for 30 days.
- Ids are canonical (default category) ids; map them to the user's own category with that
  canonical id, and ignore them when the user has none (BR-CRD-04).

## Insights (spec 9, BR-INS-01..06)

- `GET /v1/insights?cursor&limit` → `{items: [{month, monthLabel, summarySource, writtenAt}], nextCursor}`,
  newest month first. Insights are made on the 1st of each month (00:30 MYT) for the previous month.
- `GET /v1/insights/{month}` (`YYYY-MM`) → stored `summary` + `summarySource` (`ai` | `template`)
  and the **live** `facts[]` `{id, priority, text, display[]}` recalculated from the current
  payments, priority order. `changedSinceWritten: true` → show "Written before later changes".
  Show the label "Summary written by AI from the facts below." for `summarySource: ai`.
  404 `NOT_FOUND` when there is no insight for that month.
- Inbox event `insight_ready` ("Your <month> summary is ready") when a new insight is stored.

## Social: friends, groups, posts, leaderboard (spec 7, 8, 13.4)

Every social route needs consent **and** a username (403 `CONSENT_REQUIRED` / `USERNAME_REQUIRED`).
A record the caller may not see is 404 `NOT_FOUND`, never 403 (TR-SEC-01); 403 `FORBIDDEN` only
means "you can see it but only the owner/author may do this". Lists are `{items, nextCursor}`.

**Friends (BR-FRD-01..04)**

- `POST /v1/friend-requests` `{username}` **or** `{friendCode}` (the bare code or the
  `bolui://friend/<code>` QR link) → 201 `FriendRequestDto`. `status: pending, direction: out`
  normally; `status: accepted, direction: in` when the other person had already asked you (both
  asked → friends at once). Errors: 404 (no such user, or they blocked you), 403 `BLOCKED` (you
  blocked them: unblock first), 409 `ALREADY_FRIENDS`, `REQUEST_EXISTS` (pending already, or
  declined less than 7 days ago: `details.retryAfter`), `FRIEND_LIMIT_REACHED`
  (`details.who: you|them`, 500 friends).
- `GET /v1/friend-requests?direction=in|out` → pending, not expired (30 days, `expiresAt`), newest
  first. `POST /v1/friend-requests/{id}/accept | /decline` (receiver only; 410 `REQUEST_EXPIRED`).
  `DELETE /v1/friend-requests/{id}` cancels your own pending request (204).
- `GET /v1/friends` (by display name), `DELETE /v1/friends/{userId}` (204, silent, idempotent).
- `GET /v1/blocks`, `POST /v1/blocks {userId}` (removes the friendship and pending requests both
  ways; the blocked user can no longer find you), `DELETE /v1/blocks/{userId}`.

**Groups (BR-GRP-01..05)**

- `POST /v1/groups {name}` (1–40 chars) → 201 `GroupDto`; 409 `GROUP_LIMIT_REACHED` (5 groups).
  Codes look like `GRP-7KQ2` (`^GRP-[A-HJ-NP-Z2-9]{4}$`).
- `GET /v1/groups` (mine, ≤ 5), `GET /v1/groups/{id}` (members only; `members[]`, `isOwner`,
  `pendingRequestCount` for the owner). `PATCH /v1/groups/{id} {name}` and
  `POST /v1/groups/{id}/code` (new code; the old one stops working) are owner only.
- `POST /v1/join-requests {code}` (any case, `GRP-` optional) → 201; 404 for an unknown or replaced
  code; 409 `ALREADY_MEMBER` / `REQUEST_EXISTS`. Limits are checked when the owner decides:
  `GET /v1/groups/{id}/join-requests`, `POST /v1/join-requests/{id}/approve | /decline` →
  409 `GROUP_FULL` (10), `GROUP_LIMIT_REACHED` (requester in 5), `ALREADY_MEMBER`,
  410 `REQUEST_EXPIRED` (7 days).
- `DELETE /v1/groups/{id}/members/{userId}`: your own id = leave (the earliest member becomes owner;
  the last one out deletes the group); another id = remove (owner only).
- **Removed notices**: `GET /v1/me/notices` returns `{items: [{kind: "removed_from_group",
  groupName, message}]}` and consumes them, so call it once per app start and show each item once
  (BR-GRP-05). They are not part of `GET /v1/me`.

**Photos and posts (BR-PST-01..07, TR-MED-01, TR-FED-01..03)**

- `POST /v1/media/post-photo {contentType: image/jpeg|image/png, sizeBytes}` → 201
  `{key, url, method: "PUT", headers: {"Content-Type"}, expiresAt}`; 413 `PAYLOAD_TOO_LARGE` over
  5 MB, 400 for another type. Upload with an HTTP `PUT` to `url`: the raw file bytes as the body
  (no multipart) and exactly the `headers` given (the signature covers `Content-Type`; another
  type gets 403 from storage). The URL is valid 15 minutes and signed for the phone-reachable
  endpoint; an expired URL gets 403. Then create the post with `photoKey = key`. Storage does not
  limit the size, so a file over 5 MB uploads but `POST /v1/posts` refuses it (413). An upload no
  post uses is deleted after 24 hours.
- `POST /v1/posts {id (UUID v7), paymentId, caption?, photoKey?, audience: {friends, groupIds[]}}`
  → 201 `PostDto`; the same id and body again → 200 (retry-safe); different body or owner → 409
  `ID_CONFLICT`. 409 `PAYMENT_NOT_SYNCED`: push the payment with sync, then retry. Own transfers,
  no audience, captions over 280 chars or a photoKey that is not your uploaded JPEG/PNG → 400;
  a group you are not in → 404. The post is a snapshot of the server's payment (amount, shop,
  category name/colour/canonical id, `paidOn` MYT date); editing or deleting the payment later
  does not change it (ask the user "Also delete the post?" and call `DELETE /v1/posts/{id}`).
- `GET /v1/feed?cursor&limit` → visible posts newest first, each once. `photoUrl` is a 60-minute
  link (refetch the feed or the post when it expires); `reactions` has a count per kind;
  `myReaction` is yours. `paymentId` and `audience` are only filled for your own posts.
- `GET /v1/posts/{id}` (404 when not visible), `DELETE /v1/posts/{id}` (author; photo deleted).
- `PUT /v1/posts/{id}/reaction {kind: like|wow|same|ouch|smart}` sets or replaces your one reaction
  (the same kind again changes nothing); `DELETE /v1/posts/{id}/reaction` removes it. Both return
  `{postId, reactions, myReaction}`. Tapping your current reaction in the UI = DELETE.
- `GET /v1/posts/{id}/reactions` → who reacted (author only, 403 `FORBIDDEN` for other viewers).

**Leaderboard (section 8)**

- `GET /v1/groups/{id}/leaderboard?month=YYYY-MM&tab=total|food|groceries|transport|bills|housing|health|shopping|entertainment|transfer_out|other`
  (defaults: this MYT month, `total`) → `{month, isCurrentMonth, tab, tabs[{id, name, colorHex}],
  entries[{user, rank, ranked, total, isMe}]}`. Ranked members first (lowest total; ties share a
  rank, 1, 1, 3), then `ranked: false` members ("No payments yet this month", `rank: null`).
  Members only (404 otherwise).

## Notification inbox (spec 7.5, ADR 0021)

There is no push. The server stores each alert in the recipient's inbox and the app shows new
items as local notifications after it syncs.

- `GET /v1/me/notifications?after=<cursor>&limit=1..50` (default 50) → `{items: [{id, type, title,
  body, target, createdAt}], nextCursor}`, **oldest first** after the cursor. Needs consent (403
  `CONSENT_REQUIRED`). Without `after` only items from the last 24 hours are returned, so a fresh
  install does not replay old alerts.
- `nextCursor` is the position after the last item: store it and send it as `after` next time.
  It is null only when `items` is empty; then keep the cursor you had. A full page (`limit` items)
  means more may follow: ask again with the new cursor. A malformed cursor is 400
  `VALIDATION_FAILED`.
- `type` and `target` (`{type, id}`, nullable): `friend_request_received` → `friends` + request id,
  `friend_request_accepted` → `friends` + the new friend's user id, `join_request` /
  `join_approved` → `group` + group id, `new_post` / `reaction` → `post` + post id,
  `insight_ready` → `insight` + month `YYYY-MM`. `title` and `body` are ready to show; they never
  contain raw bank notification text.
- Reactions are throttled to one item per post per 10 minutes. Each type can be switched off with
  `PATCH /v1/me/notification-settings` (off = nothing is stored). Items are deleted after 30 days.
