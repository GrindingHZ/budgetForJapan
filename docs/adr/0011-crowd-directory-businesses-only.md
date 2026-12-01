# 0011. Crowd category directory: businesses only

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

A new user has no category memory. A shared shop-to-category directory built from all users' choices solves this cold start (for example ZUS Coffee is Food). Counterparties can also be people (transfers to "ALI BIN ABU"), and sharing their names or categories would leak private information.

## Decision

- Crowd votes and the directory cover **businesses only**. The counterparty class has to be business, and personal names are never sent or stored in the shared directory.
- Voters are stored as HMAC hashes (`CROWD_HASH_SECRET`), never as user ids.
- The directory gives a picked category only above the spec thresholds. Below them it gives chip options.

## Consequences

- New users get sensible suggestions on day one (seed: kev.new).
- The business/person classifier must lean toward "person" when unsure, so names are not leaked.
- `CROWD_HASH_SECRET` is a real secret on AWS. Secrets Manager generates it.
