# CLAUDE.md

Tiko: offline-first Android personal task manager in Flutter. No accounts, no network, no integrations. The workflow follows the sibling projects Kasvo and Patty: feature-first `lib/`, encrypted SQLite, injected clock and ids, seams with fakes, strict test-first. Read `PROCESS.md`, `docs/ARCHITECTURE.md` and the relevant `specs/` file before changing anything.

## Environment (cloud container)
```bash
export PATH=/opt/flutter/bin:$PATH ANDROID_HOME=/opt/android
git config --global --add safe.directory /opt/flutter
```
- Flutter 3.50.4 and Android SDK 36 live in `/opt`. If missing, install Flutter from `storage.googleapis.com/flutter_infra_release/releases/` and SDK packages `platform-tools`, `platforms;android-36`, `build-tools;36.0.0` with `sdkmanager`.
- Maven Central can answer 429. Fix: `mkdir -p ~/.gradle/init.d && cp scripts/maven_mirror.init.gradle ~/.gradle/init.d/`. The widget test also needs `-ProbolectricRepo=https://maven-central.storage-download.googleapis.com/maven2`.

## Commands
```bash
flutter pub get
dart format --set-exit-if-changed lib test tool integration_test
flutter analyze
flutter test
dart run tool/check_manifest.dart
scripts/spec_check.sh
flutter build apk --debug
(cd android && ./gradlew :app:testDebugUnitTest)   # widgets
```

## Rules
- Work on the session's `claude/...` branch only. No PR, merge or force-push unless asked.
- Lower layers never import higher ones; see `docs/ARCHITECTURE.md`.
- Loop: spec, then `test:` (red), then `feat:` (green); end commits with the attribution lines the session gives.
- Import Material from `package:material_ui/material_ui.dart`.
- Colours only from `TikoColors` through the theme; fixed colours only in `lib/design/`.
- All changes to data go through `Store`, so undo, trash and backup cover them.
- Never add a network permission, analytics, ads or accounts.
- Dependencies need a reason in `docs/ARCHITECTURE.md`.

## State
See `ROADMAP.md` for phase status and `CHANGELOG.md` for releases.
