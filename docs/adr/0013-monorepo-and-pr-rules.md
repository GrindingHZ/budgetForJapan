# 0013. One monorepo, Conventional Commits, PR rules and per-package releases

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The project has a Flutter app, a Kotlin simulator app, a NestJS API, a Node simulator worker, seed tooling and CDK infrastructure. Contract changes cross the app/API boundary often. The history should show a well-kept project (section 18).

## Decision

- **One GitHub monorepo** laid out as in spec 11.3. There are no npm workspaces: each Node package has its own lockfile, and the root `package.json` holds only commitlint, lefthook and prettier.
- **Conventional Commits** with TR-VC-05 scopes, enforced by commitlint in the lefthook `commit-msg` hook and on PR titles in CI. Two extra scopes are allowed for bots: `deps` (Renovate) and `release` (release-please).
- **PRs**: short-lived branches `<type>/<phase>-<topic>`, ≤ 400 changed lines aimed (size labels), the template in `.github/pull_request_template.md`, CODEOWNERS approval, squash merge, linear history.
- **CI**: `ci.yml` detects changed areas with `dorny/paths-filter` and calls the reusable area workflows. The final `all-green` job is the single required check: it passes only when every triggered job passed, and skipped areas count as passed.
- **Releases**: release-please in monorepo mode tags `mobile-vX.Y.Z` and `api-vX.Y.Z`. A mobile tag builds and publishes the APK (15.6). An API tag deploys prod. Each merge to `main` deploys AWS dev.
- During the hackathon, before the GitHub remote exists, ADR 0007 applies.

## Consequences

- An app + API contract change can land in one reviewed change, and the drift checks catch any mismatch.
- CI cost stays low because untouched areas are skipped.
- Branch protection needs only one stable check name (`all-green`), even when workflows change.
