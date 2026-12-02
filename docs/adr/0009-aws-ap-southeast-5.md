# 0009. Cloud: AWS ap-southeast-5 (Malaysia) with CDK

- Status: Superseded by 0020
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Users and data are in Malaysia. The owner chose AWS (spec 0.1, Cloud). The Malaysia region ap-southeast-5 is newer than Singapore (ap-southeast-1) and may be missing some services.

## Decision

- Everything runs in **ap-southeast-5**: VPC (2 AZs, 1 NAT), RDS PostgreSQL 16, S3 (media, releases), ECS Fargate behind an ALB, EventBridge Scheduler, Secrets Manager, CloudWatch, ECR.
- Infrastructure is AWS CDK v2 (TypeScript) in `infra/cdk`, with stacks `network`, `data`, `api`, `jobs` and `releases`, and environments `dev` and `prod` chosen with `-c env=…`.
- If a service we need is missing in ap-southeast-5, we use ap-southeast-1 for that service only and write a new ADR.
- Synth never does AWS lookups (AZs are given explicitly, and there are no `fromLookup` calls), so CI can synth without credentials.

## Consequences

- Data stays in Malaysia, and the phone is close to the servers.
- Local development uses Docker Compose (Postgres, LocalStack S3) instead of AWS.
- No service gaps have been found so far. Any that appear get an ADR.
