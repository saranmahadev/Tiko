# Architecture

One Flutter app, one encrypted database, no network.

## Layers

| Folder in `lib/` | What it holds | May import |
|---|---|---|
| `domain/` | Tasks, repeats, reminders, search: plain Dart | itself |
| `platform/` | The `Device` seam to Android | domain |
| `data/` | Store, database, planner, backup, snapshots, import and export, lock | domain, platform |
| `design/` | Theme and logo | itself |
| `ui/` | Shared widgets and dialogs | domain, platform, design, app |
| `app/` | Start-up, `Deps`, cues, reminder and widget sync | anything |
| one folder per feature | `today`, `capture`, `tasks`, `plan`, `lists`, `search`, `settings`, `backup`, `lock`, `shell` | anything |

`test/app/layers_test.dart` enforces the lower rows.

## How a change flows

A screen calls `Planner`. `Planner` writes through `Store.change`, which wraps every write in one database transaction, keeps the previous documents for undo, then tells listeners what happened (an `Edit`). Screens rebuild, sounds play, and reminders and the widgets are brought up to date. A failed action rolls back.

Screens read through `TaskIndex`, which groups tasks by day and by parent and is rebuilt only after tasks change. Actions on many tasks take the index once before writing.

## Data

One table of JSON documents (`kind`, `id`, `data`) in SQLite encrypted with SQLite3 Multiple Ciphers, and one for attachment bytes. See decision 0003.

| Kind | Fields |
|---|---|
| `task` | `title`, `notes`, `date`, `remindAt`, `repeat`, `priority`, `listId`, `parentId`, `someday`, `createdAt`, `completedAt`, `deletedAt`, `sample` |
| `list` | `name`, `icon` |
| `file` | `taskId`, `name`, `size` |
| `setting` | `value` |

A new field needs no migration: absent means unset. A change to what a field means does need one, and from the first public release on, data written by an older version must keep opening.

## Encryption and copies

The database key is 32 random bytes in the Android Keystore. A backup is one binary file encrypted from a passphrase (PBKDF2 with 600,000 rounds, AES-GCM); attachments are capped at 50 MB in total so that it can always be opened again. Daily snapshots are in the app's private storage, keyed by the database key, with each attachment stored once: they undo mistakes but do not survive uninstalling. Slow key work and large encryption run on another isolate.

Android needs two things without the app running. The next 60 notifications are plain text in private storage. What the widgets show is encrypted there with a second Keystore key. With a PIN set, notifications carry no titles and the widgets get counts only. Android cloud backup and phone-to-phone transfer are off, since the key would not travel with the data.

## Widgets

The eight widgets are Android `RemoteViews`; `tool/make_widgets.py` writes their layouts and colours, and `lib/data/widget_data.dart` decides what they hold. A tap opens `WidgetTapActivity`, which draws nothing. It either opens the app, or queues a change such as `done:<id>:<day>`, shows it at once, and has Dart apply it: the running app if there is one, otherwise `widgetMain` in a short-lived engine with no screen. An inexact alarm does the same after midnight. The day in a tick stops a second tap on an old widget from finishing the next repeat.

## Dependencies and why

| Package | Why |
|---|---|
| material_ui | Material widgets, as in the sibling projects |
| sqlite3 (hook `source: sqlite3mc`) | encryption at rest |
| path, path_provider | database file location |
| flutter_secure_storage | database key in the Android Keystore |
| cryptography | PBKDF2 for the PIN, AES-GCM for backups; pure Dart |
| integration_test (dev) | runs the real app on a device; not shipped |
| JUnit, Robolectric (Android test) | draws the widgets with Android's own `RemoteViews` on the build machine; not shipped |

Device features (files, notifications, widgets, sounds) go through `lib/platform/device.dart` to Kotlin, so no package or permission is added for them.

## Known limits

- While the app is closed, widgets are redrawn only when tapped or after midnight, and only the next 60 reminders and a week of summaries are scheduled.
- Widgets follow the phone's light or dark theme, not the one chosen in Tiko, and use the phone's font.
- Alarms are inexact, so a notification can be a few minutes late.
- A task has one reminder.
- Everything is held in memory. This is comfortable for tens of thousands of tasks.
