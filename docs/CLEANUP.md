# Cleanup and optimisation plan

Audit of 2.0.0 on 29 December 2026. Nothing below is done yet.

## Short version

- The screens are clean, but the layers under them still serve the old app. Some of that is visible: an old "if-then" reminder still rings and cannot be turned off.
- `lib/` has 7,268 lines and `test/` 2,114. The dead code is modest. Most clutter is in `specs/`, where 70 old design boards make up 538 KB.
- Speed is fine today and will slow as finished tasks pile up.
- App size is not worth chasing. The APK is 21 MB, of which about 19.7 MB is the Flutter engine, the compiled app and encrypted SQLite.

## 1. Fix first: leftovers that change behaviour

| Problem | Effect on you | Fix | Checked by |
|---|---|---|---|
| Old if-then reminders still schedule | "When I sit down" rings; the task shows reminders as Off | Drop `ifThen` and `cueAt`, and clear them from stored tasks | Test run |
| Old calendar events show as tasks | They appear in Today and count towards progress | Turn into ordinary tasks, remove `event` | Test run |
| Old start dates still hide tasks | A task can be missing from Today with nothing on screen to explain it; a future one still sits in Inbox | Remove `start` and clear it | Test run (Inbox), code (Today) |
| Old "dropped" tasks | In no list; only search finds them | Move to Trash | Code |
| Deleting a list or recovering a task makes no sound | Feels broken next to other actions | Match cues to the labels in use now | Test run |
| Each daily snapshot holds every attachment | Up to 8 copies of all files on the phone | Store each attachment once; snapshots refer to it | Code |

Stored tasks are changed once, at start, through `Store`, after the automatic "before" copy is written.

## 2. Remove: code nothing uses

| What | Where |
|---|---|
| Focus background sound (353 KB) and its player | `ambient.wav`, `Sounds.kt`, `Device.ambient` |
| `start` and `finish` cues and sounds; labels for habits, snooze, Fresh Start | `domain/cue.dart`, `res/raw`, `tool/make_sounds.py` |
| Bulk add | `Planner.addOutline`, `domain/outline.dart` (keep the small bit import needs) |
| Query language (`p<=2`, `deadline<7d`, `#tag`) | `domain/query.dart`, down to plain word search |
| Unused helpers | `reminderLabel`, `clearChecks`, `Device.shareText`, `Store.undoLabel` |
| Fields of removed features | About 20 getters on `Task` and `Project` |
| Edit history (see question 1) | `Planner._remember`, `history` |

**Edit history.** Every edit saves a full copy of the task, up to 30 per task, and no screen can show or restore them. They go into every backup, and each edit searches all of them (0.2 ms with none, 1.7 ms with 40,000). Undo and Trash do not depend on them.

## 3. Optimise

Timings are from a test build on this machine. They show how cost grows; a phone release build will differ.

| Tasks stored | Today list | Week in Plan | Month marks |
|---|---|---|---|
| 200 | 1 ms | 3 ms | 8 ms |
| 2,000 | 6 ms | 16 ms | 54 ms |
| 10,000 | 27 ms | 66 ms | 204 ms |

Finished tasks are never cleared, and every completion of a repeating task adds one, so the count only rises.

1. **Index tasks by day and by parent** in the planner, rebuilt only when data changes. Today every list, day chip and task card reads every task again.
2. **Move backup and PIN key work off the screen thread.** A passphrase backup took about 1 s at 200,000 rounds here (the app uses 120,000), and the screen cannot move while it runs.
3. **Take the daily snapshot after the first frame, off the screen thread.**
4. **Schedule reminders only when they change.** Every edit now recomputes them from all tasks.

## 4. Tidy the structure

Moves and renames only, with no behaviour change.

- `organise/` holds one file: move it to `search/`.
- `own/` becomes `data/` screens and `lock/`.
- Move `TaskCard` and `PriorityBars` out of `ui/common.dart` into `tasks/`, so shared UI no longer imports a screen.
- Arrange `test/` to mirror `lib/`, replacing the folders named after old build phases, and merge tests that check the same thing twice.

## 5. Tidy the documents

- Delete `specs/design/` (70 boards of the old app; git history keeps them).
- Replace the 16 feature files with one per current area, holding only live criteria. Keep the check that every ticked criterion has a test.
- Shorten `ROADMAP.md` to what is open. `CHANGELOG.md` already records the history.
- Update `specs/decisions/0002-open-decisions.md` (it still mentions "daily free time") and `README.md`.
- CI: also check formatting of `integration_test/`.

## Keep

Encrypted storage, undo, Trash, backup and restore, daily snapshots, the four export formats, the importers, app lock, widget, quick tile, shortcuts, share-to-Tiko, reminders, repeats (including the finer rules old tasks may carry), the dyslexia font and high contrast. All have a screen or an Android entry point, and the five packages are all used.

## Order of work

Each step is its own commit and must pass the full check before the next.

1. Fix the leftovers (section 1).
2. Delete dead code (section 2).
3. Speed (section 3), with a timing test so it stays fixed.
4. Structure (section 4).
5. Documents (section 5).

## Questions for you

1. **Edit history:** remove it? Recommended: yes.
2. **Habits, journal entries and other records of removed features:** they are still stored and backed up, but unseen. Keep them, or delete them? Recommended: keep, as they cost little and deleting cannot be undone.
3. **Old events, dropped tasks and start dates:** happy with the fixes in section 1? Recommended: yes.
