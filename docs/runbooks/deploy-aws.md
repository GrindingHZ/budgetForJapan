# Deploy to AWS (ap-southeast-5)

Covers spec 15.5, TR-VC-15 and ADRs 0009 and 0014. The CDK app is in `infra/cdk`. Its stacks are `bolui-<env>-network`, `-data`, `-api`, `-jobs` and `-releases`.

## Environments

| CDK env | App flavor                      | API host           | APP_ENV   |
| ------- | ------------------------------- | ------------------ | --------- |
| `dev`   | staging (`my.bolui.app.staging`) | `api-dev.<domain>` | `staging` |
| `prod`  | prod (`my.bolui.app`)            | `api.<domain>`     | `prod`    |

Use one AWS account per environment. The ECR repository is called `api` in each account.

## Context values

Pass these with `-c key=value`, or put them in the env's block in `cdk.json`.

| Key                              | Required for deploy                                          | Default (synth only)                     |
| -------------------------------- | ------------------------------------------------------------ | ---------------------------------------- |
| `env`                            | yes                                                          | none                                     |
| `account`                        | yes                                                          | 111111111111 (dev) / 222222222222 (prod) |
| `domain`                         | yes                                                          | `bolui.example`                           |
| `certificateArn`                 | yes: ACM cert in ap-southeast-5 for the API host             | dummy ARN                                |
| `hostedZoneId`, `hostedZoneName` | no: if set, an alias record is created                       | none                                     |
| `githubRepo`                     | yes: `owner/repo` trusted by the OIDC roles                  | `bolui-app/bolui`                          |
| `githubOidcProviderArn`          | no: set it if the account already has a GitHub OIDC provider | provider is created                      |
| `clerkAuthorizedParties`         | yes in prod                                                  | empty                                    |
| `alarmEmail`                     | no                                                           | none                                     |
| `apiDesiredCount`                | no                                                           | 2                                        |

Synth needs no AWS credentials: `make infra-synth`.

## First deploy (per environment)

```bash
cd infra/cdk && npm ci
export ARGS="-c env=dev -c account=<id> -c domain=<domain> -c certificateArn=<arn> -c githubRepo=<owner/repo>"
npx cdk bootstrap aws://<id>/ap-southeast-5
# 1) No image exists yet, so start the service with 0 tasks
npx cdk deploy --all $ARGS -c apiDesiredCount=0
```

2. **Fill in the app secret** `bolui-dev/app` in Secrets Manager. The keys are `CLERK_SECRET_KEY`, `CLERK_JWT_KEY`, `CLERK_WEBHOOK_SECRET`, `ANTHROPIC_API_KEY` and `FCM_SERVICE_ACCOUNT_JSON`. `CROWD_HASH_SECRET` is generated, so leave it. `DATABASE_URL` is its own secret (`bolui-dev/database-url`) and is built from the RDS credentials automatically.
3. **Push the first image and migrate**: run the `deploy` workflow (`workflow_dispatch`, environment dev), or do it by hand:
   ```bash
   REPO=$(aws ssm get-parameter --name /bolui/dev/api/ecr-repo-uri --query Parameter.Value --output text)
   aws ecr get-login-password | docker login --username AWS --password-stdin ${REPO%/*}
   docker build services/api --target prod -t $REPO:dev && docker push $REPO:dev
   ```
4. Deploy again with 2 tasks: `npx cdk deploy bolui-dev-api $ARGS`.
5. DNS: point `api-dev.<domain>` at the `AlbDnsName` output (or pass `hostedZoneId`).
6. Check: `curl https://api-dev.<domain>/health` returns 200, and `http://` redirects (301) to HTTPS.

## GitHub configuration (OIDC, no static keys)

| GitHub setting                               | Value                                                                              |
| -------------------------------------------- | ---------------------------------------------------------------------------------- |
| Variable `AWS_DEPLOY_ROLE_ARN_DEV` / `_PROD` | role `bolui-<env>-deploy-github` (jobs stack)                                       |
| Variable `AWS_RELEASE_ROLE_ARN` (env prod)   | role `bolui-prod-release-github` (releases stack)                                   |
| Variable `AWS_DIFF_ROLE_ARN` (optional)      | a read-only role that can assume the CDK lookup role, used for `cdk diff` comments |
| Variable `CDK_DEV_CONTEXT_ARGS` (optional)   | e.g. `-c account=… -c domain=… -c certificateArn=…`                                |
| Environments                                 | `dev`, `prod`. Add required reviewers to `prod`.                                   |

The roles trust `repo:<owner/repo>:environment:<env>`, plus `ref:refs/heads/main` for dev.

## Every deploy (`.github/workflows/deploy.yml`)

- Merge to `main` with changes under `services/api/**` deploys **dev**. The tag `api-vX.Y.Z` (release-please) deploys **prod**.
- Steps: build the `prod` target → push `:<sha>` and `:<env>` → run `node dist/database/migrate.js` as a one-off task of the jobs task definition (the deploy stops if it exits non-zero) → `update-service --force-new-deployment` → wait until the service is stable.
- The ECS deployment circuit breaker rolls back automatically if the new tasks fail `/health`.

## Jobs

EventBridge Scheduler group `bolui-<env>-jobs`, timezone Asia/Kuala_Lumpur:

| Schedule         | Expression           | Command                              |
| ---------------- | -------------------- | ------------------------------------ |
| insights-monthly | `cron(30 0 1 * ? *)` | `node dist/jobs/insights-monthly.js` |
| cleanup-daily    | `cron(0 3 * * ? *)`  | `node dist/jobs/cleanup-daily.js`    |
| account-deletion | `rate(15 minutes)`   | `node dist/jobs/account-deletion.js` |

Run a job by hand:

```bash
aws ecs run-task --cluster bolui-dev --task-definition bolui-dev-jobs --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[$(aws ssm get-parameter --name /bolui/dev/network/private-subnet-ids --query Parameter.Value --output text)],securityGroups=[$(aws ssm get-parameter --name /bolui/dev/jobs/security-group-id --query Parameter.Value --output text)]}" \
  --overrides '{"containerOverrides":[{"name":"job","command":["node","dist/jobs/cleanup-daily.js"]}]}'
```

Each job takes a Postgres advisory lock, so a double start does nothing (TR-JOB-01).

## Alarms (SNS topic `bolui-<env>-alarms`)

- `bolui-<env>-api-5xx-rate`: 5xx above 2% of requests (2 × 5 min)
- `bolui-<env>-api-p95-latency`: p95 target response time above 1 s (3 × 5 min)
- `bolui-<env>-rds-cpu-high`: RDS CPU above 80% (3 × 5 min)
- `bolui-<env>-jobs-start-failed`: Scheduler could not start a job. The rule `bolui-<env>-job-failed` also sends a message when a job task stops with a non-zero exit code.

## Rollback

```bash
REPO=…; OLD=<previous git sha>
docker pull $REPO:$OLD && docker tag $REPO:$OLD $REPO:dev && docker push $REPO:dev
aws ecs update-service --cluster bolui-dev --service bolui-dev-api --force-new-deployment
```

Migrations only go forward (TR-VC-13). A rollback that needs schema changes is a new migration, shipped as a hotfix.

## Logs

CloudWatch log groups `/bolui/<env>/api` and `/bolui/<env>/jobs`, kept 30 days. Logs are JSON (pino), and bodies are never logged (TR-SEC-03).
