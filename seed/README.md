# BoLui seed (spec 15.4)

Deterministic seed for the local stack: 10 personas with payments, categories, plans,
My accounts, friends, groups, posts with photos, reactions and crowd votes
(TR-SEED-01..04). The same input gives the same rows: PRNG seed 42 (mulberry32) and a
fixed "now".

```bash
make up && make seed          # from the repo root (runs npm ci + npm run seed here)
npm run seed:dry              # no DB / S3 / Clerk: summary + out/snapshot.json
npm test                      # determinism + every E2E precondition
npm run lint && npm run build
```

## What `npm run seed` does

1. Refuses to run when `NODE_ENV=production` or the `DATABASE_URL` host is not
   `localhost`, `127.0.0.1`, `::1` or `postgres` (the compose service), unless `--force`.
2. Builds the whole seed in memory and checks every precondition below
   (`src/generate/checks.ts`); a broken YAML edit fails here, before anything is written.
3. Writes `out/snapshot.json` (git-ignored) and prints a summary.
4. Clerk (TR-SEED-04): with `CLERK_SECRET_KEY` (must be `sk_test_…` unless `--force`) each
   persona is found or created as `<username>+clerk_test@example.com` (test code 424242) and
   its Clerk id stored in `users.clerk_user_id`. Without a key this is skipped and users keep
   `seed_<username>`; local and CI sign in with `AUTH_MODE=dev` + `X-Dev-User: <username>`
   (the API finds dev users by username).
5. Uploads 5 placeholder JPEGs (800×600, made by a tiny built-in encoder) to
   `S3_BUCKET` under `posts/{userId}/{uuid}.jpg` (TR-MED-01). If S3 is unreachable the posts
   are seeded without photos and a warning is printed.
6. In one transaction: empties every table in `public` except `typeorm_migrations`
   (`TRUNCATE … RESTART IDENTITY CASCADE`), restarts `sync_change_seq` at 1, inserts all rows.

The API migrations must have run first (`cd services/api && npm run migration:run`; the api
container also runs them on start).

### `sync_change_seq` is restarted

Restarting the sequence makes `change_seq` identical on every run. It also moves the
sequence backwards, which a real phone must never see: a phone that synced against the
previous seed holds a cursor past the new values and would skip changes. After a re-seed,
sign out and in again on the emulator (or clear app data) so it pulls from 0. Use
`--keep-seq` to leave the sequence where it is (seeded rows then get new, higher values).
Never run the seed against a database real phones sync with.

## Environment

| Variable | Default | Notes |
| --- | --- | --- |
| `DATABASE_URL` | `postgres://bolui:bolui@localhost:5433/bolui` | host port 5433 (compose) |
| `SEED_NOW` | `2026-11-30T12:00:00+08:00` | all dates are relative to it |
| `CROWD_HASH_SECRET` | `local-dev-crowd-hash-secret-not-for-prod` | must equal the API's (compose uses this value) |
| `S3_BUCKET`, `S3_ENDPOINT`, `AWS_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `S3_FORCE_PATH_STYLE` | set by `make seed` for LocalStack | unset `S3_BUCKET` = no photos |
| `CLERK_SECRET_KEY`, `CLERK_API_URL` | unset, `https://api.clerk.com/v1` | optional |

## Time span

"Now" is 30 Nov 2026 12:00 MYT, so the seed holds full September and October and November
to date (up to the day before "now"; nothing in the last 3 hours, so a live E2E capture never
collides with a seeded payment). It also holds **August as a lead-in month**: insights need
history before the month they describe (F06 recurring needs the last 3 months, F03/F11
averages need 2 earlier months), and E2E-10 asks for the *October* insight. Memory (90 days)
starts on 1 September, so August does not change any suggestion. kev.new has only the last
two weeks; aiman.k has nothing in November.

## Data files

- `businesses.yaml` – 67 Malaysian businesses: printed names (branches), canonical category,
  amount range, hours, the Appendix C templates they are paid through, and the counterparty
  class the phone computes (checked by the generator: every print and template must give one
  key and the declared class).
- `personas/<username>.yaml` – profile, plan, My accounts, custom categories, payment items
  and posts. Items are one of `business`, `person` (+ `template`), `cash` (manual entry),
  `reload` (TnG reload, own transfer) or `atm` (marked own transfer); scheduled by `day: N`
  or `perMonth: [min, max]` (optionally `weekday: 0-6` or `weekdays: true`). Amounts are
  quoted strings: `amount: "12.50"`, `amount: ["5.00", "9.00"]` or `amounts: [4 values]`
  (Aug, Sep, Oct, Nov). `category` is a canonical id, `"@ref"` of a custom category or
  `null`; `categories: [..]` cycles; `noise`, `hidden`, `mirror` (the other persona receives
  the same money, used for siti.a → hafiz.r). Counts in a partial month scale with the days
  available.
- `groups.yaml` – the 7 groups of the spec table; `tieInPreviousMonth` makes two members'
  October totals equal by adding IKEA purchases to the lower one (TC-LB-01).
- `friends.yaml` – friendships, the pending and declined requests and the block.

## Rules the seed follows (so rows look exactly like synced phone data)

- Counterparty name cleaning, key and class: a 1:1 port of the phone's `MerchantNormalizer`,
  `CounterpartyKey` and `CounterpartyClassifier` (BR-CAP-07, BR-KEY-01/02, Appendix A
  lists); each template carries its exact rule's kind and capture format.
- Own transfer: reload/top-up text or a key in My accounts (BR-OWN-01).
- `dedup_key`: sha256 of `package|amount|30-min bucket` (unique per user, as the phone's
  UNIQUE index needs); manual payments use `manual:<id>`.
- Ids are UUID v7 with the record's own time and PRNG random bits.
- Default categories exactly as `CategoriesService.ensureDefaults` (epoch `updatedAt`,
  device `server`); other synced rows have version 1, `client_updated_at` after the payment
  time, device `seed-<username>`, and `change_seq` from the sequence in insert order.
- Crowd votes and directory: the API's rules (business only, canonical ids only, no own
  transfers, one vote per user per key + type = their most-used canonical category, ties most
  recent); voter hash = HMAC-SHA256(`CROWD_HASH_SECRET`, user id). `test/parity.test.ts`
  imports the API's `crowd.rules.ts` / `categories.rules.ts` and the simulator's templates
  and checks the copies agree.

## Preconditions checked on every run (and in `npm test`)

| Scenario | What the seed guarantees |
| --- | --- |
| TR-SEED-03, E2E-02 | ZUS Coffee, Jaya Grocer, Petronas and TNB each paid by 6 personas as business payments in the same canonical category: crowd picks food / groceries / transport / bills (≥ 5 voters, ≥ 70 %). kev.new has no ZUS Coffee history. |
| TR-SEED-03, E2E-03 | "KEDAI RUNCIT AH SENG" appears nowhere. |
| E2E-01 | meiling: ≥ 3 Jaya Grocer payments in the last 90 days, all Groceries (memory picks). |
| E2E-04 | siti.a: 9 transfers to HAFIZ BIN RAHMAN in 90 days, a third each Bills, Groceries, Transfer to people (chips, no pick); hafiz.r receives them as Repayment. |
| E2E-05 | aiman.k: TnG reloads saved as own transfers; no payment of any kind in November (unranked in UM Gang). |
| E2E-07 | danieltan and meiling are friends and in Housemates PJ; danieltan has 3 photo posts. |
| E2E-08 | Office Lunch, November: farah.saves first (also after hiding her largest payment), weijie last. |
| TC-LB-01 | Office Lunch, October: raj.k and meiling have equal totals (ranks 1, 2, 2, 4). |
| TC-LB-05 | raj.k's "Client lunches" works like Food and holds payments. |
| TC-LB-07 | kev.new joined Gym Bros on 20 November. |
| E2E-09 | kev.new is in exactly 5 groups; YTL Hack Crew has all 10. |
| E2E-10 | danieltan: ≥ 8 ZUS Coffee payments under RM 30 every month (F05); Spotify RM 16.90 every month (F06). |
| F11 | raj.k: October income +39 % vs the average, November −18 % (commission). |
| Friends | 3–9 friends each; pending kev.new → raj.k; aiman.k → weijie declined 3 days ago (inside the 7-day wait); danieltan blocked raj.k, both in Badminton Sunday, not friends. |

## Known gap (not fixable in the seed)

E2E-02 posts TnG "You have paid RM6.90 to ZUS COFFEE." `tng_paid_to` has no rule kind and
"ZUS COFFEE" has no Appendix A business word, so by BR-KEY-02 the phone classes it
`unknown` and never asks the crowd directory. The seed's ZUS Coffee payments go through
Maybank "SPENT … AT" and Google Wallet taps (business by rule kind), so the directory entry
exists; the scenario needs a spec or app decision (for example treating TnG "paid … to" as a
merchant payment).
