# 0003. Full sync, including the raw notification text

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Payments are captured from bank and wallet notifications on the phone. We had to decide what goes to the server: only derived fields (amount, shop, category), or everything, including the raw notification text. The raw text helps when a parser rule is wrong, during restore on a new phone, and for fixing parsers when banks change their formats. It is also sensitive: it can contain balances and partial account numbers (Appendix F).

## Decision

**Full sync.** Every _saved_ payment goes to the server, including `rawNotificationText`. Waiting (unchecked) payments stay on the phone until the user saves them.

Safeguards:

- The user consents at sign-up.
- RDS storage is encrypted at rest (`infra/cdk` data stack), and connections use TLS.
- The logger redacts `rawNotificationText`, `caption`, `email` and `token`, and request/response bodies are never logged (TR-SEC-03).
- The raw text is never shared with other users or sent to the AI. The AI only gets the cleaned shop name and direction.
- Deleting the account removes everything on the server (BR-ACC-08).

## Consequences

- Restoring on a new phone and parser debugging work from server data.
- The server now holds sensitive text. Column-level encryption with KMS is a post-hackathon item (Appendix F).
- Seed data and tests must use made-up text from the Appendix C templates, never real notifications.
