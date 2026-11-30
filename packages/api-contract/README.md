# @saku/api-contract

`openapi.json` is the REST contract between the Saku Android app and the API (spec 13.3–13.4,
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
keys are sorted recursively and the file ends with a newline. It is generated with dev auth enabled,
so the dev-only routes (`tag: dev`, e.g. `GET /v1/dev/users`) are documented; they do not exist on
staging or prod servers.

## Conventions the app relies on

- Base path `/v1` (health is `/health`). JSON in camelCase. Timestamps ISO-8601 UTC with `Z`.
- Money is a string with exactly 2 decimals (`"12.50"`), never a number.
- Every app request sends `X-App-Version: <versionCode>` and `X-App-Env: <ENV_NAME>`
  (426 `UPGRADE_REQUIRED` / 400 `WRONG_ENVIRONMENT`, TR-NET-08).
- Auth: `Authorization: Bearer <Clerk session token>`; with `AUTH_MODE=dev` servers,
  `X-Dev-User: <username>` instead (security scheme `devUser`).
- Errors: `{"error": {"code", "message", "details"}}` with the codes in schema `ErrorCode`.
  Map codes, never messages.
- Lists: `{items, nextCursor}`; `nextCursor` is null at the end.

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
