# 0010. Sync model: local outbox, last write wins, soft deletes

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The app must work offline. Notifications are captured even without network, and the user saves payments on the phone. Data must reach the server and a second device. CRDTs and operational transforms are more than this data needs: each record usually has one editor, the user.

## Decision

- Every local change writes the record and an **outbox** entry in the same drift transaction.
- The sync engine pushes outbox batches (`POST /v1/sync/push`) and pulls changes since a cursor (`/v1/sync/pull`).
- Conflicts are resolved **last write wins per record**, using the record's `updatedAt`, clamped by the server against clock skew (TR-SYN-11).
- Deletes are **soft** (tombstones), and `cleanup-daily` purges them after 90 days.
- Client-generated ids make pushes idempotent and safe to retry.

## Consequences

- The rules are simple and testable (TC-SYN-*). Restore on a new phone is a full pull.
- Two devices editing the same record at nearly the same time: the later edit wins. This is accepted.
- Tombstones must be kept long enough for offline devices. 90 days is the limit.
