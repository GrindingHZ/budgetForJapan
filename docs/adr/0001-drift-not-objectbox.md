# 0001. Local database: drift (SQLite), not ObjectBox

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The app keeps waiting (unchecked) payments, the sync outbox, category memory and caches on the phone. Koban, the app BoLui is ported from, already captures payments from notifications and has tested capture, parsing and duplicate rules written against SQLite. ObjectBox was considered because it is fast and has a simple object API.

The owner settled this on 30 Nov 2026 (spec 0.1, Mobile stack).

## Decision

Use **drift** (SQLite) as the only local database in `apps/mobile`. The native capture queue on the Kotlin side also uses SQLite.

- Schema changes are drift `schemaVersion` steps with migration tests (TR-VC-13).
- Generated `*.g.dart` files are committed and checked in CI (TR-VC-12).
- Money is stored as TEXT with exactly 2 decimals, never REAL.

## Consequences

- Koban's duplicate checks and queries port almost unchanged, including their tests.
- SQL gives us indexes, transactions and joins for the duplicate window and memory lookups.
- build_runner is needed for drift. It shares the build with freezed, which affects how we write the API client (see ADR 0004).
- ObjectBox's sync product is not used. Sync is our own outbox (ADR 0010).
