# 0020. Host on Render and Supabase instead of AWS

- Status: Accepted (supersedes 0009 and 0014)
- Date: 2 Dec 2026
- Deciders: product owner

## Context

The AWS setup (CDK stacks, ECS, RDS, ALB, NAT, OIDC deploy roles) is heavy to operate for one small API, and
the owner's AWS account turned out to be a project-based Free plan account without the access the stacks need.

## Decision

- The API runs as one Render web service in a Render project, set up by hand ([deploy](../runbooks/deploy-render.md)).
  Render deploys on every push to `main` that touches `services/api`, and the start command runs migrations first.
- Scheduled jobs run inside the API with `@nestjs/schedule` (Malaysia time); Postgres advisory locks keep
  them single even with more than one instance.
- Supabase hosts Postgres (reached through the session pooler, which works over IPv4) and photo storage
  (through its S3-compatible endpoint). Photo uploads use presigned PUT URLs; abandoned uploads are deleted
  by the daily clean-up job instead of bucket lifecycle rules.
- APKs and the updater's `latest.json` are GitHub Release assets. Only the app is versioned with
  release-please.
- One hosted environment: the app has `dev` (local) and `prod` flavors; the staging flavor is removed.

## Consequences

- `infra/cdk` and the AWS deploy workflows are deleted.
- The free Render plan sleeps when idle and would pause the jobs, so the service uses the Starter plan.
- Photo size is enforced when the post is created (HeadObject), not by the upload URL.
