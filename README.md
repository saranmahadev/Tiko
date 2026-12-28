# Tiko

Offline-first personal task manager for Android. No account, no network, no integrations.

It plans with the time you really have, lets you recover without guilt, and keeps your data on your phone.

## Status
0.9.0. Phases 0 to 8 of [`ROADMAP.md`](ROADMAP.md) are built and tested off-device. Not yet tried on a phone, and part of the [drafted feature set](specs/00-product.md) is still to build (see Phase 9 in the roadmap).

## Build and check
Flutter 3.50.4, Android SDK 36. Android 8 or later.

```bash
flutter pub get
dart format --set-exit-if-changed lib test tool
flutter analyze
flutter test
dart run tool/check_manifest.dart
scripts/spec_check.sh
flutter build apk --release --split-per-abi --target-platform android-arm64
scripts/check_apk_permissions.sh build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

## Signing
Without `android/key.properties` a release APK is signed with the machine's debug key. Android will not install an update signed with a different key, so set up your own key before keeping real data in it:

```bash
keytool -genkey -v -keystore android/release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias tiko
printf 'storeFile=release.jks\nstorePassword=...\nkeyAlias=tiko\nkeyPassword=...\n' > android/key.properties
```

Neither file is committed. The release workflow reads the same values from the secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`. Keep a copy of the key: losing it means reinstalling.

## Documents
[`PROCESS.md`](PROCESS.md), [`specs/`](specs/README.md), [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), design boards in `specs/design/`.
