# Roadmap

Each phase is a release (0.N.0) with an exit gate, built test-first (see [PROCESS.md](PROCESS.md)). A phase is done when every criterion in its spec is `[x]` or `[?]` and the gate passes. Feature IDs (S1, C2 ...) are from [`specs/00-product.md`](specs/00-product.md). Boards: `specs/design/`.

Legend: `[x]` done, `[?]` needs a device, `[ ]` todo.

| Phase | Release | Work | Exit gate | Status |
|---|---|---|---|---|
| 0 Foundation | 0.1.0 | Theme, font, encrypted store, shell, no-network guard | Builds; the database is unreadable without its key | [x] |
| 1 Tasks and capture | 0.2.0 | Guided entry, quick forms, bulk add, inbox, detail, subtasks, projects, tags, priority, estimate | A task goes from guided entry to done without typing syntax | [x] |
| 2 Dates and recovery | 0.3.0 | Start, planned and deadline dates, repeats, reminders, snooze, upcoming, Fresh Start | Slipped tasks are re-planned in one screen; repeats land on the right day | [x] |
| 3 Organise and find | 0.4.0 | Search, query filters, bulk edit, someday, templates, sequential and blocked, history, undo, trash | Any change can be undone; a saved filter finds the right tasks | [x] |
| 4 Plan the day | 0.5.0 | Honest Day, morning plan, views, What now, stuck tasks, if-then, shutdown, reviews, goals | Capacity warns before overbooking | [x] |
| 5 Focus and habits | 0.6.0 | Timer, time tracking, habits, routines, journal | Focus time shows on the task; a rest day keeps a streak | [x] |
| 6 Insight | 0.7.0 | Trends, estimate factor, best hours, year, life timeline, suggestions | Every total matches the underlying records | [x] |
| 7 Data ownership | 0.8.0 | Encrypted backup, export, importers, app lock | A backup restores everything on a fresh install | [x] |
| 8 Android and polish | 0.9.0 | Notifications, widget, shortcuts, tile, share target, onboarding, accessibility, release | Release APK passes the permission check | [x] |
| 9 Writing and order | 0.10.0 | Rich notes, ordering, sections, milestones, field types, palette | Notes tick, order sticks | [x] |
| 10 Dates and views | 0.11.0 | Custom snooze, series edits, time zones, digests, list, calendars, events, board, timeline | Blocks move by drag | [x] |
| 11 Depth and insight | 0.12.0 | Focus mode, shrink, goals, cues, monthly review, suggested day, rewards, spaces | A suggested day can be accepted | [x] |
| 12 Files and access | 0.13.0 | Attachments, snapshots, keys, swipes, font, guidelines | A snapshot restores with its files | [x] |
| 13 Sound and haptics | 0.14.0 | Cues across the app, sounds, settings | Every cue plays and can be turned off | [x] |
| 14 Stable | 1.0.0 | First-use fixes, screen sweep, journeys | A beginner finds what they add and loses nothing | [x] |
| 15 Simpler | 2.0.0 | New screens, fewer features, animated welcome, new dark theme | One obvious way to add, plan and catch up | [x] |

Phases 1 to 13 describe the app as first built. 2.0 removed focus, habits, journal, insights and many views; `specs/features` marks them `[-]`.

## Checkpoint: device testing
- [ ] Walk every `[?]` item on a real phone, then tag the release

## Later, needs a decision or a device
| Feature | Why it waits |
|---|---|
| P7a, P8a sync and end-to-end encryption | Needs a server, which means hosting and the first network permission |
| D8 location reminders | Needs location permission, including in the background |
| C5 voice capture, C6 text recognition | Needs microphone or camera, and an on-device model |
| A4 search by meaning | Needs a bundled language model |
| X7 translations, date formats and right-to-left | Needs translators |
| K5 a Things importer | Things has no standard export file; a CSV or plain list imports |
| K4 attachments in JSON, CSV, Markdown and ICS export | Those formats hold text; attachments are in the encrypted backup |
| T4 coloured tags | Left out to keep the monochrome design |

## Open decisions
See [`specs/decisions/0002-open-decisions.md`](specs/decisions/0002-open-decisions.md).
