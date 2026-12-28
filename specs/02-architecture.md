# Architecture and dependencies

Flutter, Android first. `lib/` layout: `domain/` (pure Dart), `data/` (store, encrypted database, backup, import and export), `design/`, `platform/` (device seam), then one folder per feature. Clock and ids are injected.

## Storage
One table of JSON documents (`kind`, `id`, `data`) in SQLite encrypted with SQLite3 Multiple Ciphers. `Store` holds everything in memory and writes through, so views filter in Dart. This gives one path for undo, history, trash, backup and delete-everything, and new fields need no schema migration. See decision 0003.

## Dependencies and why
| Package | Why |
|---|---|
| material_ui | Material widgets, as in the sibling projects |
| sqlite3 (hook `source: sqlite3mc`) | encryption at rest |
| path, path_provider | database file location |
| flutter_secure_storage | database key in the Android Keystore |
| cryptography | PBKDF2 for the PIN, AES-GCM for backups; pure Dart |

Device features (share, files, notifications, widget) go through `lib/platform/device.dart` to Kotlin, so no package or permission is added for them.
