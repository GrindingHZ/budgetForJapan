# 0014. AWS deploy pipeline conventions

- Status: Superseded by 0020
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Spec 15.5 asks for: on `main`, build the image, push it to ECR, run migrations as a one-off ECS task, and deploy the service. It also asks for jobs run by EventBridge Scheduler from the same image. Two tools could both own the task definitions, CDK and the deploy workflow, and they would then overwrite each other.

## Decision

- **CDK owns the task definitions.** The API and jobs task definitions use the mutable image tag `api:<env>` (`dev` or `prod`). `deploy.yml` pushes `:<git sha>` and `:<env>`, runs migrations with the jobs task definition (`node dist/database/migrate.js`, the API's `migration:run:prod`, as a command override), then runs `update-service --force-new-deployment` and waits until the service is stable. ECS resolves the tag to a digest at deployment time.
- **Names come from SSM.** CDK writes `/bolui/<env>/…` parameters (cluster, service, ECR URI, subnets, security group, jobs family, releases bucket and base URL). The workflows read them, so no ARNs are hard-coded in CI.
- **OIDC only.** The network stack creates the GitHub OIDC provider. The jobs stack has the deploy role and the releases stack has the release role, trusted for `repo:<owner/repo>:environment:<env>` (and `main` for dev). There are no static AWS keys.
- **Scheduler** uses the universal target `aws-sdk:ecs:runTask` with the full RunTask request as input, so the per-job command override is explicit. Timezone is `Asia/Kuala_Lumpur`.
- **DATABASE_URL** is its own Secrets Manager secret, built by CloudFormation from the generated RDS credentials (a dynamic reference, so it is never in the template), with `sslmode=no-verify` (TLS inside the VPC, RDS CA not bundled yet).
- First deploy: deploy with `-c apiDesiredCount=0`, push the first image, then deploy with 2 (`docs/runbooks/deploy-aws.md`).

## Consequences

- Re-running `cdk deploy` never rolls back an image that CI deployed.
- A rollback means pushing the older `:<sha>` as `:<env>` again and forcing a new deployment (runbook).
- The API image must contain `dist/database/migrate.js`, `dist/jobs/insights-monthly.js`, `dist/jobs/cleanup-daily.js` and `dist/jobs/account-deletion.js`, and its Dockerfile must have a `prod` target.
