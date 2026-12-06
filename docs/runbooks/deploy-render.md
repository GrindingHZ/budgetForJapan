# Deploy: Supabase + Render

The API runs as one Render web service; the scheduled jobs run inside it. Supabase provides the Postgres database and photo storage. Render redeploys on every push to `main` that touches `services/api`, and runs migrations on start.

Pick the **Singapore** region on both.

## 1. Supabase project

1. supabase.com → **New project**: name `bolui`, a strong database password (save it), region **Southeast Asia (Singapore)**.
2. **Connect** → **Session pooler** → copy the URI, put your password in it and add `?sslmode=no-verify` at the end:
   `postgresql://postgres.<ref>:<password>@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres?sslmode=no-verify`
   This is `DATABASE_URL`. Use the session pooler: Render can't reach Supabase's direct (IPv6) address.

## 2. Supabase storage

1. **Storage** → **New bucket** → `post-photos`, **Public: off**. Optionally limit uploads to 5 MB and `image/jpeg, image/png`.
2. Storage settings → **S3 Connection**: turn on S3 access, copy the **Endpoint** (`S3_ENDPOINT`) and **Region** (`AWS_REGION`).
3. **New access key** → copy the **Access key ID** (`AWS_ACCESS_KEY_ID`) and **Secret access key** (`AWS_SECRET_ACCESS_KEY`); the secret is shown once.

## 3. Render service

1. render.com → sign in with GitHub and allow access to `GrindingHZ/budgetForJapan`. Add a payment card for the Starter instance.
2. **New** → **Project** → `BoLui`, environment `Production`.
3. In the project: **New** → **Web Service** → the repository, then:

   | Field             | Value                                   |
   | ----------------- | --------------------------------------- |
   | Name              | `bolui-api`                             |
   | Language          | Node                                    |
   | Branch            | `main`                                  |
   | Region            | Singapore                               |
   | Root Directory    | `services/api`                          |
   | Build Command     | `npm ci --include=dev && npm run build` |
   | Start Command     | `npm run start:prod`                    |
   | Instance Type     | Starter                                 |
   | Health Check Path | `/health`                               |
   | Auto-Deploy       | On Commit                               |

   The Free instance sleeps after 15 minutes idle, which makes the first request slow and stops the scheduled jobs.

4. Environment variables:

   | Key                                                                       | Value                                                                                                                                   |
   | ------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
   | `NODE_ENV`                                                                | `production`                                                                                                                            |
   | `NODE_VERSION`                                                            | `22`                                                                                                                                    |
   | `CROWD_HASH_SECRET`                                                       | **Generate**, or `openssl rand -hex 32`                                                                                                 |
   | `DATABASE_URL`                                                            | From step 1                                                                                                                             |
   | `S3_ENDPOINT`, `AWS_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | From step 2                                                                                                                             |
   | `S3_BUCKET`                                                               | The bucket name from step 2, exactly (production uses `post_photos`). A mismatch makes every photo upload fail with 404 `NoSuchBucket`. |
   | `CLERK_SECRET_KEY`                                                        | Clerk secret key (`sk_test_…` until Clerk production is set up)                                                                         |
   | `ILMU_API_KEY`                                                            | ILMU key: the main AI provider. Optional; see [ADR 0026](../adr/0026-ilmu-main-ai-provider.md) before setting it                        |
   | `ANTHROPIC_API_KEY`                                                       | Anthropic key: the fallback when ILMU is set, the only provider otherwise (both empty uses the built-in fake)                           |

5. **Deploy Web Service**, then check `https://<service>.onrender.com/health` returns `{"status":"ok","db":"ok"}`.

## 4. Point the app at it

In GitHub → Settings → Environments → `prod`, set the variable `API_BASE_URL_PROD` to the Render URL. Releases build the app against it ([release APK](release-apk.md)). If the URL differs from `https://bolui-api.onrender.com`, also update `apps/mobile/env/prod.json`.

## Operations

- **Logs**: Render → `bolui-api` → **Logs**.
- **Run a job by hand**: Render → `bolui-api` → **Shell** → `npm run job:insights` (or `job:cleanup`, `job:account-deletion`).
- **Database**: Supabase → **Table Editor** / **SQL Editor**; backups under **Database → Backups**.
- **Roll back**: Render → `bolui-api` → **Events** → an earlier deploy → **Rollback**. Migrations only go forward, so a schema fix ships as a new migration.
