# Contributing to BoLui

These rules apply to people and coding agents alike (spec section 18).

> **Hackathon note (ADR 0007).** Until the GitHub repository exists, commits go straight to `main` as one-line Conventional Commits. Everything below about branches, PRs, reviews and required checks applies from the moment the remote exists.

## Setup

1. Follow [docs/runbooks/local-setup.md](docs/runbooks/local-setup.md): Docker, Node 22+, fvm with Flutter 3.41.4, the Android SDK, JDK 17.
2. Install the root tooling and git hooks:
   ```bash
   npm ci
   npx lefthook install
   ```
   - **pre-commit**: `dart format` and `flutter analyze` on staged mobile files, `eslint --fix` on staged TypeScript (api, sim-worker, seed), `prettier` on staged TS/JSON/YAML/Markdown.
   - **commit-msg**: commitlint.
   - CI runs the same checks, so skipping hooks only delays the failure.
3. `make up && make seed`.

## Branches (TR-VC-01…04)

- `main` is always releasable. Nobody pushes to it directly. Every change arrives through a pull request.
- Branch names are `<type>/<phase>-<short-topic>`, for example `feat/p1-capture-queue`, `fix/p3-sync-stale-merge`, `chore/p0-ci-path-filters`. Allowed types: feat, fix, refactor, test, docs, chore, ci, build, perf.
- A branch lives at most 3 working days. Split bigger work behind a feature flag in `core/config`.
- Merging is squash only, with linear history, an approval from a CODEOWNER, conversations resolved, and the branch up to date.

## Commits and PR titles (TR-VC-05, 06)

Use Conventional Commits with an area scope:

```
feat(mobile): add check-payments swipe
fix(api): reject tokens from the other Clerk instance
test(sim): cover duplicate summary notifications
ci: cache gradle in mobile workflow
feat(api)!: rename sync cursor field

BREAKING CHANGE: /v1/sync/pull now returns `nextCursor`.
```

Scopes: `mobile`, `capture`, `api`, `sync`, `ai`, `social`, `insights`, `contract`, `sim`, `fake-bank`, `seed`, `infra`, `docs`. The bots also use `deps` (Renovate) and `release` (release-please). The scope is optional, as in `ci: …`. The PR title becomes the squash commit, so it follows the same format, and CI checks it.

## Pull requests (TR-VC-09…13)

- One purpose per PR. Aim for ≤ 400 changed lines, excluding generated files. Above 800, split it unless it is a pure move or rename. CI adds a `size/*` label.
- Open a draft early, and mark it ready when CI is green. Fill in the template: link the phase issue ("Part of #N") and the rule ids (BR-, TR-, TC-). App changes need a screenshot or a recording from the emulator.
- The author never approves their own PR. A PR written by an agent is reviewed by a person, or by a second agent plus the owner's final approval. Answer review comments with a commit or a reply.
- Generated files are committed: `openapi.json`, drift and freezed `*.g.dart` / `*.freezed.dart`. CI regenerates them and fails on any difference.
- Schema changes are **new** migration files (TypeORM and drift), with a migration test. Never edit a merged migration.
- An API change updates `packages/api-contract/openapi.json` (`make openapi`), and the hand-written Dart client and its contract test (ADR 0004).
- A rule or constant change updates spec Appendix A and adds an ADR.
- No secrets in git (gitleaks runs on every PR). Never put raw notification text in logs or fixtures. Use the Appendix C templates.

## CI

`ci.yml` finds the changed areas and runs only those workflows: `mobile`, `api`, `fake-bank`, `sim-worker`, `infra`, plus `pr-hygiene` (commitlint on the title, gitleaks, size label). The **`all-green`** job is the single required check. It passes when every triggered job passed. Add the label `run-emulator` to a PR to run the Patrol suite on an emulator.

## Test levels

| Level                     | Command                                                                             |
| ------------------------- | ----------------------------------------------------------------------------------- |
| API unit + coverage       | `npm --prefix services/api run test:cov`                                            |
| API e2e (Docker required) | `make test-e2e`                                                                     |
| sim-worker                | `make test-sim`                                                                     |
| Mobile                    | `make test-mobile` (from the root) or `fvm flutter test` (in `apps/mobile`)         |
| Android unit              | `cd apps/mobile/android && ./gradlew :app:testDevDebugUnitTest`                     |
| Patrol (emulator)         | `cd apps/mobile && patrol test --flavor dev --dart-define-from-file=env/local.json` |
| Infra                     | `cd infra/cdk && npm test && npx cdk synth -c env=dev`                              |
| Everything quick          | `make test`                                                                         |

A phase (spec 16) is done when all its exit tests pass in CI, or on the emulator for device tests, with the output attached to the PR.

## Releases (TR-VC-14…16)

- release-please (monorepo mode) keeps one release PR per package: `apps/mobile` → tag `mobile-vX.Y.Z`, `services/api` → tag `api-vX.Y.Z`. Each package has its own `CHANGELOG.md`.
- Merging a mobile release PR builds the signed APK, uploads it, and updates `android/latest.json` ([docs/runbooks/release-apk.md](docs/runbooks/release-apk.md)). The Android versionCode (`+N` in `pubspec.yaml`) must increase with every release.
- Merging an API release PR deploys prod. Every merge to `main` that touches the API deploys AWS dev ([docs/runbooks/deploy-aws.md](docs/runbooks/deploy-aws.md)).
- Hotfixes are a PR to `main` plus a patch release. A `release/mobile-vX.Y` branch is cut only when an old app version needs a fix.

## When the GitHub repository is created

1. Push `main`. Turn on branch protection as in TR-VC-04, with the required check **`all-green`**. Turn on secret scanning with push protection.
2. Run the `labels` workflow (`workflow_dispatch`). Create milestones P0…P8 and I1…I3.
3. Replace the placeholder team handles in `.github/CODEOWNERS`.
4. Install Renovate. Set the repository variables and secrets listed in the deploy and release runbooks.
