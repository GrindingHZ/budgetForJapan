# Saku – mobile app (Flutter, Android)

Flutter 3.41.4 through fvm (`.fvmrc`). Run every command from this folder.

```
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter test
fvm flutter run --flavor dev --dart-define-from-file=env/local.json
cd android && ./gradlew :app:testDevDebugUnitTest
```

Flavors: `dev` (my.saku.app.dev), `staging` (my.saku.app.staging), `prod` (my.saku.app).
Environment files: `env/local.json` (emulator), `env/local-usb.json` (USB phone with
`adb reverse`), `env/staging.json`, `env/prod.json`, read only through `lib/core/config/env.dart`.
