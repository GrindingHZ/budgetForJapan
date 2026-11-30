# Local setup

This runbook gets the whole BoLui stack running on one machine: Docker stack, Android emulator, the dev app, and the Fake Bank simulator. It follows spec 15.1–15.3 and 12.8.

## 1. Tools

| Tool                                           | Version                                                                | Install                                       |
| ---------------------------------------------- | ---------------------------------------------------------------------- | --------------------------------------------- |
| Docker Desktop (or Docker Engine + Compose v2) | Compose ≥ 2.20                                                         | docker.com                                    |
| Node                                           | 22 LTS (Docker images use `node:22-alpine`; newer local versions work) | `brew install node@22`                        |
| fvm                                            | latest                                                                 | `brew tap leoafarias/fvm && brew install fvm` |
| Flutter                                        | **3.41.4** via fvm (ADR 0006)                                          | `cd apps/mobile && fvm install`               |
| Android SDK + platform-tools (`adb`)           | API 35/36 images                                                       | Android Studio                                |
| JDK                                            | 17                                                                     | `brew install --cask temurin@17`              |

Do not use the global `flutter` binary (3.27 is too old). Always run `fvm flutter …` from `apps/mobile`.

Install the root git hooks once (ADR 0013):

```bash
npm ci            # root tooling: commitlint, lefthook, prettier
npx lefthook install
```

## 2. Start the stack

```bash
cp .env.example .env          # optional: only needed for tools you run on the host
make up                       # postgres, localstack, api, sim-worker (waits until healthy)
make ps
curl -s localhost:3000/health # -> 200
make seed                     # 10 personas (spec 15.4)
```

| Service         | Host port       | Notes                                                                                                                               |
| --------------- | --------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| api             | 3000            | `AUTH_MODE=dev`, `AI_PROVIDER=fake`, runs migrations on start                                                                       |
| sim-worker      | 7070            | Fake Bank outbox and scenarios                                                                                                      |
| localstack (S3) | 4566            | buckets `app-media-local` (media) and `bolui-releases` (local updater)                                                               |
| postgres        | **5433** → 5432 | `postgres://bolui:bolui@localhost:5433/bolui`. Inside Compose it is `postgres:5432`. Set `POSTGRES_HOST_PORT` to change the host port. |
| adminer         | 8080            | `make up-tools`, then server `postgres`, user/password/db `bolui`                                                                    |

Useful commands: `make logs SERVICE=api`, `make down` (keeps data), `make down-v` (deletes the database volume).

Check that the media bucket exists:

```bash
docker compose exec localstack awslocal s3 ls
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:4566/app-media-local   # 200
```

## 3. Emulator

The AVD **`Medium_Phone_API_36`** already exists on the dev machine. Use a Google Play system image if you need Google sign-in or FCM (spec 15.2).

```bash
emulator -avd Medium_Phone_API_36 &
adb devices
```

On the emulator, the host PC is `10.0.2.2`. The dev flavor calls `http://10.0.2.2:3000`, and clear-text HTTP is allowed only for 10.0.2.2 and localhost, only in the dev flavor (TR-NET-03). S3 upload URLs are signed for `http://10.0.2.2:4566` (`S3_PUBLIC_ENDPOINT`, TR-NET-04).

## 4. Run the app

```bash
make mobile-run       # fvm flutter run --flavor dev --dart-define-from-file=env/local.json
make grant-listener   # notification access without the Settings screen
```

`make grant-listener` runs
`adb shell cmd notification allow_listener my.bolui.app.dev/my.bolui.app.listener.ExpenseNotificationListener`.

Sign in with dev auth: in `AUTH_MODE=dev` the app sends `X-Dev-User: <username>`. Use a seeded persona such as `meiling` or `kev.new`.

### Real phone on USB

```bash
make adb-reverse      # adb reverse tcp:3000, tcp:4566, tcp:7070
cd apps/mobile && fvm flutter run --flavor dev --dart-define-from-file=env/local-usb.json
```

Start the API with `S3_PUBLIC_ENDPOINT=http://localhost:4566 make up`, so upload URLs work through adb reverse.

### Real phone on Wi-Fi

Use `http://<PC LAN IP>:3000`, open the firewall for ports 3000, 4566 and 7070, and set `S3_PUBLIC_ENDPOINT=http://<LAN IP>:4566`. The LAN IP must also be in the dev flavor's network security config.

## 5. Fake Bank and scenarios

```bash
make fake-bank              # builds the 5 flavors and runs adb install for each
make sim SCENARIO=morning   # plays services/sim-worker/scenarios/morning.yaml
```

The five Fake Bank apps ("Maybank (Fake)", "TnG (Fake)", "Grab (Fake)", "Google Wallet (Fake)", "Generic (Fake)") use the real package names. They will not install where the real app is installed. Each one long-polls `http://10.0.2.2:7070/v1/outbox/<package>`. Open each Fake Bank app once so its foreground service starts, and allow its notifications.

## 6. Tests

| Level                                  | Command                                                                             |
| -------------------------------------- | ----------------------------------------------------------------------------------- |
| API unit                               | `make test-api`                                                                     |
| API e2e (Testcontainers, needs Docker) | `make test-e2e`                                                                     |
| sim-worker                             | `make test-sim`                                                                     |
| Mobile unit/widget                     | `make test-mobile`                                                                  |
| All of the above except e2e            | `make test`                                                                         |
| Infra                                  | `make infra-synth`                                                                  |
| Patrol on emulator                     | `cd apps/mobile && patrol test --device emulator-5554 --flavor dev --dart-define-from-file=env/local.json` (see e2e-emulator.md) |

## Troubleshooting

- **Port 5432 in use**: that is expected. Compose publishes Postgres on 5433. Use `localhost:5433` from the host.
- **LocalStack unhealthy**: `docker compose logs localstack`. The healthcheck waits until the init script has created `app-media-local`. The image is pinned to 4.9, because newer images may require an auth token.
- **App gets `400 WRONG_ENVIRONMENT`**: the API's `APP_ENV` must equal the app's `ENV_NAME` (`dev` for env/local.json).
- **Phone cannot reach the API**: check `adb reverse --list` on a USB phone. On the emulator, use `10.0.2.2`, never `localhost`.
