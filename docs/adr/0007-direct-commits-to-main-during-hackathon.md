# 0007. Direct commits to main during the hackathon

- Status: Accepted (temporary)
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Section 18 requires every change to arrive through a reviewed pull request with squash merge, branch protection and green required checks (TR-VC-01, TR-VC-04). On 30 Nov 2026 there is no GitHub remote for the repository yet, so pull requests, reviews and required checks are not possible.

## Decision

Owner decision, 30 Nov 2026:

- Until the GitHub repository exists, commits go **straight to `main`**, one commit per logical change, with **one-line Conventional Commits** messages and the TR-VC-05 scopes (for example `feat(api): add health module`, `ci: add path-filtered workflows`).
- commitlint (the lefthook `commit-msg` hook) still applies. gitleaks and the no-secrets rule (TR-VC-08) still apply.
- Once the GitHub repository exists, all of section 18 applies from the next change: branch protection on `main`, PRs using the template, CODEOWNERS review, the `all-green` required check, squash merge, and release-please.

## Consequences

- History stays readable and release-please can still read it later.
- Until the remote exists there is no second reviewer and no CI gate. Developers run `make test`, `make test-e2e` and `cd infra/cdk && npm test` locally before committing.
- When the remote is created: push `main`, turn on branch protection and secret scanning, run the `labels` workflow, and create the P0–P8 and I1–I3 milestones (see CONTRIBUTING.md).
