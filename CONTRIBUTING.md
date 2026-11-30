# Contributing

## Setup

1. Follow [local setup](docs/runbooks/local-setup.md).
2. Install the git hooks: `npm ci && npx lefthook install`. They format and lint staged files and check the commit message.

## Commits

One-line [Conventional Commits](https://www.conventionalcommits.org) with a scope, for example `feat(mobile): add check-payments swipe` or `fix(api): reject expired tokens`.

Scopes: `mobile`, `capture`, `api`, `sync`, `ai`, `social`, `insights`, `contract`, `infra`, `docs` (bots also use `deps` and `release`).

Commits go straight to `main` for now (ADR 0007). Once branch protection is on, every change is a squash-merged pull request whose title follows the same format.

## Rules

- Generated files are committed: `packages/api-contract/openapi.json` (`make openapi`) and the drift `*.g.dart` files. CI fails if they are out of date.
- An API change updates the contract and the app's API client and contract tests.
- Schema changes are new migrations (TypeORM and drift), never edits to merged ones.
- No secrets in git; gitleaks runs in CI. Never put raw notification text in logs or fixtures.

## CI

`ci.yml` runs only the workflows for the areas a change touches (`mobile`, `api`, `infra`) plus PR checks. The `all-green` job is the one required check.

## Releases

release-please keeps one release PR per package: `apps/mobile` → `mobile-vX.Y.Z`, `services/api` → `api-vX.Y.Z`.

- A mobile release builds the signed APK and updates `android/latest.json` ([release APK](docs/runbooks/release-apk.md)). The versionCode (`+N` in `pubspec.yaml`) must increase every release.
- An API release deploys prod; every API change on `main` deploys AWS dev ([deploy AWS](docs/runbooks/deploy-aws.md)).
