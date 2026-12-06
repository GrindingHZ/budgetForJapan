# Local setup

## Tools

| Tool                         | Version                                       |
| ---------------------------- | --------------------------------------------- |
| Docker Desktop               | Compose v2                                    |
| Node                         | 22+                                           |
| fvm                          | `brew tap leoafarias/fvm && brew install fvm` |
| Flutter                      | 3.41.4: `cd apps/mobile && fvm install`       |
| Android SDK + platform-tools | Android Studio                                |
| JDK                          | 17                                            |

Use `fvm flutter …` from `apps/mobile`, not the global `flutter`.

## Backend

```bash
cp .env.example .env    # Clerk secret key, AI keys (optional)
make up
curl localhost:3000/health
```

| Service         | Host port | Notes                                                   |
| --------------- | --------- | ------------------------------------------------------- |
| api             | 3000      | Runs migrations on start, reloads on code changes       |
| postgres        | 5433      | `postgres://bolui:bolui@localhost:5433/bolui`           |
| localstack (S3) | 4566      | Stand-in for Supabase Storage; bucket `app-media-local` |

After editing `.env`, run `docker compose up -d api`. `make down` stops the stack; `make down-v` also deletes its data.

After pulling API changes, run `docker compose restart api` so new migrations run; the code reloads on its own, but migrations only run when the api starts.

## App on the emulator

```bash
emulator -avd Medium_Phone_API_36 &
make mobile-run
make grant-listener
```

The emulator reaches this machine at `10.0.2.2`. Sign in with Clerk; test emails like `you+clerk_test@example.com` accept the code `424242`.

### Phone on USB

```bash
make adb-reverse
cd apps/mobile && fvm flutter run --flavor dev --dart-define-from-file=env/local-usb.json
```

Photo uploads also need the API to sign S3 links for `localhost`: set `S3_PUBLIC_ENDPOINT: http://localhost:4566` for the api service in `docker-compose.yml`.

## Troubleshooting

- **The emulator can't reach anything (sign-in spins).** Its DNS goes stale after the Mac sleeps or changes network; `adb shell ping -c1 google.com` says `unknown host`. Cold-boot it: `adb emu kill`, then `emulator -avd Medium_Phone_API_36 -no-snapshot-load`. Reinstall the dev app afterwards if it is gone.
- **`400 WRONG_ENVIRONMENT`**: the app's `ENV_NAME` must be `dev` for the local API.
- **Never use `localhost` on the emulator**; it is `10.0.2.2`.
