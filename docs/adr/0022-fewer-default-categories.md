# 0022. Fewer default categories

- Status: Accepted
- Date: 3 Dec 2026
- Deciders: product owner

## Context

Spec 5.1 had 17 default categories (11 Spent, 6 Received). The owner finds the list too long to
pick from on a card and asked for "just a few", with plain one-word names.

## Decision

Nine defaults, ids kept where they survive:

| Id        | Name      | Type     | Bucket / income  |
| --------- | --------- | -------- | ---------------- |
| food      | Food      | Spent    | Wants            |
| groceries | Groceries | Spent    | Needs            |
| transport | Transport | Spent    | Needs            |
| bills     | Bills     | Spent    | Needs            |
| shopping  | Shopping  | Spent    | Wants            |
| savings   | Savings   | Spent    | Savings          |
| other     | Other     | Spent    | Wants            |
| income    | Income    | Received | Counts as income |
| refund    | Refunds   | Received | Not income       |

Retired ids merge into a remaining default: housing, health → bills; entertainment → shopping;
transfer_out → other; salary, side_income, gift_in, other_income → income; repayment → refund.

- API migration `FewerCategories1764806400000` remaps payments, "Works like…" canonical ids, crowd
  votes (directory counts of merged ids are added up) and posts; adds the `income` row for every
  user; tombstones the retired default rows; renames untouched defaults (Food & Dining → Food,
  Bills & Utilities → Bills, Savings & Investments → Savings, Refund → Refunds) and keeps names
  the user changed; clears the AI category cache. Changed synced rows keep their client
  `updatedAt` and get a new `change_seq`, so phones pull them and no newer phone edit loses.
- App database version 2 makes the same change on the phone, also in waiting cards and pending
  outbox changes, without marking rows dirty, and clears the suggestion cache.
- Sync push maps a retired id from an older app to its new default instead of rejecting it.

## Consequences

- Each 50/30/20 bucket still has at least one default; leaderboard tabs are Food, Groceries,
  Transport, Bills, Shopping, Other.
- Users lose the split between merged categories (for example salary vs. gifts); a user who wants
  it back adds a custom category that works like Income.
- The API must be deployed before the app update reaches phones: an old API rejects payments in
  `income`.
- Stored insight facts and post category names keep the old names (they are snapshots).
