# Architecture and dependencies

Flutter, Android first. `lib/` layout: `domain/` (pure Dart), `data/` (store, encrypted database, backup, import and export), `design/`, `platform/` (device seam), then one folder per feature. Clock and ids are injected.

## Storage
One table of JSON documents (`kind`, `id`, `data`) in SQLite encrypted with SQLite3 Multiple Ciphers. `Store` holds everything in memory and writes through, so views filter in Dart. This gives one path for undo, history, trash, backup and delete-everything, and new fields need no schema migration. See decision 0003.

Attachments (up to 10 MB each) are in a `blob` table of the same encrypted database, so their bytes are read only when asked for. Daily snapshots are encrypted files in the app's private storage, keyed by the database key: they undo mistakes but do not survive uninstalling.

## Dependencies and why
| Package | Why |
|---|---|
| material_ui | Material widgets, as in the sibling projects |
| sqlite3 (hook `source: sqlite3mc`) | encryption at rest |
| path, path_provider | database file location |
| flutter_secure_storage | database key in the Android Keystore |
| integration_test (dev) | runs the real app on a device; not shipped |
| cryptography | PBKDF2 for the PIN, AES-GCM for backups; pure Dart |

Device features (share, files, notifications, widget) go through `lib/platform/device.dart` to Kotlin, so no package or permission is added for them.

## Outside the database
Android needs these without the app running, so they are plain text in the app's private storage: the next 60 notifications and the widget's lines. With a PIN set, notifications carry no titles and the widget lists nothing. Automatic Android backup is off.

## Known limits
- The widget and the scheduled notifications refresh when the app is opened or data changes, not at midnight.
- Alarms are inexact, so a notification can be a few minutes late.
- A persistent reminder repeats hourly, four times.

## Data from before 2.0
Habits, journal entries, goals and other records of removed features stay in the database and in backups. No screen shows them.
