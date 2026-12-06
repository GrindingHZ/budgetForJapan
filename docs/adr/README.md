# Architecture Decision Records

Each record follows the format Status / Context / Decision / Consequences. Section 0.1 decisions of the spec are recorded first (spec 18.4). Any change to the spec gets a new ADR (TR-PH-02). An accepted ADR is not edited later: a new ADR supersedes it.

| #                                                       | Decision                                                              | Status                              |
| ------------------------------------------------------- | --------------------------------------------------------------------- | ----------------------------------- |
| [0001](0001-drift-not-objectbox.md)                     | Local database: drift (SQLite), not ObjectBox                         | Accepted                            |
| [0002](0002-rest-not-graphql.md)                        | API style: REST with OpenAPI, not GraphQL                             | Accepted                            |
| [0003](0003-full-sync-with-raw-text.md)                 | Full sync, including the raw notification text                        | Accepted                            |
| [0004](0004-hand-written-dart-client.md)                | Hand-written typed dio client, checked against openapi.json           | Accepted (changes TR-API-00 / 11.3) |
| [0005](0005-app-name-saku.md)                           | App name: Saku                                                        | Superseded by 0018                  |
| [0006](0006-flutter-sdk-via-fvm.md)                     | Flutter SDK pinned to 3.41.4 with fvm                                 | Accepted                            |
| [0007](0007-direct-commits-to-main-during-hackathon.md) | Direct commits to main during the hackathon                           | Accepted (temporary)                |
| [0008](0008-clerk-auth.md)                              | Authentication with Clerk, plus a dev mode                            | Accepted; Google superseded by 0023 |
| [0009](0009-aws-ap-southeast-5.md)                      | Cloud: AWS ap-southeast-5 (Malaysia) with CDK                         | Superseded by 0020                  |
| [0010](0010-outbox-lww-sync.md)                         | Sync model: local outbox, last write wins, soft deletes               | Accepted                            |
| [0011](0011-crowd-directory-businesses-only.md)         | Crowd category directory: businesses only                             | Accepted                            |
| [0012](0012-ai-suggest-never-pick.md)                   | AI suggests categories and never picks them                           | Partly superseded by 0024           |
| [0013](0013-monorepo-and-pr-rules.md)                   | One monorepo, Conventional Commits, PR rules and per-package releases | Accepted                            |
| [0014](0014-aws-deploy-pipeline.md)                     | AWS deploy pipeline conventions                                       | Superseded by 0020                  |
| [0015](0015-ai-sdk-notes.md)                            | AI SDK usage notes and insight fact interpretations                   | Accepted                            |
| [0016](0016-clerk-flutter.md)                           | clerk_flutter behind AuthGateway; dev sign-in only in dev builds      | Accepted; Google superseded by 0023 |
| [0017](0017-merchant-payment-rule-kind.md)              | "Paid … to" notifications are merchant payments                       | Accepted                            |
| [0018](0018-app-name-bolui.md)                          | App name: BoLui (supersedes 0005)                                     | Accepted                            |
| [0019](0019-remove-simulator-seed-and-dev-auth.md)      | Remove the simulator, seed data and dev sign-in                       | Accepted                            |
| [0020](0020-render-and-supabase.md)                     | Host on Render and Supabase instead of AWS                            | Accepted                            |
| [0021](0021-local-notifications-instead-of-push.md)     | Local notifications instead of push                                   | Accepted                            |
| [0022](0022-fewer-default-categories.md)                | Fewer default categories (17 to 9) and the id mapping                 | Accepted                            |
| [0023](0023-email-code-sign-in-only.md)                 | Email-code sign-in only (Google removed)                              | Accepted                            |
| [0024](0024-ai-reads-each-notification.md)              | AI reads each captured notification; own names masked                 | Accepted; changed by 0025           |
| [0025](0025-learned-notification-templates.md)          | Learned notification templates shared across users                    | Accepted                            |
| [0026](0026-ilmu-main-ai-provider.md)                   | ILMU as the main AI provider, Claude as the fallback                  | Accepted                            |

## Adding an ADR

1. Copy the newest file, take the next number, and use a short kebab-case slug.
2. Fill in Status (Proposed, Accepted, Superseded by NNNN), Date, Context, Decision and Consequences.
3. Add a row to the table above, and link the ADR from the PR description.
