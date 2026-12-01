# 0006. Flutter SDK pinned to 3.41.4 with fvm

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The machines we build on have an old global Flutter (3.27), which is too old for our packages. Koban was built with Flutter 3.47. Some of the newest package releases need Dart 3.12. We need every developer, agent and CI run on exactly the same SDK.

## Decision

- `apps/mobile/.fvmrc` pins `{"flutter": "3.41.4"}` (Dart 3.11). Everyone runs `fvm flutter …` / `fvm dart …` from `apps/mobile`, never the global `flutter`.
- CI installs the same version (`FLUTTER_VERSION: "3.41.4"` in `mobile.yml` and `release-mobile.yml`) and fails if `.fvmrc` says otherwise.
- Package versions are picked so they resolve on Dart 3.11 (for example flutter_riverpod 3.1.x, go_router 17.x). pub picks older releases where the newest need Dart 3.12.
- Renovate does not bump the Flutter SDK. An upgrade is a deliberate PR that changes `.fvmrc` and both workflows, with a new ADR.

## Consequences

- Builds are the same everywhere, and the version is visible in the repo.
- We stay a little behind Koban's 3.47. Porting Koban code may need small API adjustments.
- Developers need fvm installed (`brew install fvm`; see `docs/runbooks/local-setup.md`).
