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

## Phase 9, not built yet

These are in [`specs/00-product.md`](specs/00-product.md) but had no criterion in phases 0 to 8. Nothing here exists in the app unless it says what part does.

| Priority in draft | Missing |
|---|---|
| P1 | T1 Markdown, links and checklists in notes (notes are plain text) |
| P1 | T3, O9 manual ordering and drag to reorder (only the board drags) |
| P1 | O1 sections inside projects |
| P1 | O10 command palette (search exists) |
| P1 | K6 scheduled automatic backups (backup is manual) |
| P1 | X1, X2 remappable keys and configurable swipes (both are fixed) |
| P1 | X4 dyslexia-friendly font; a full WCAG audit |
| P2 | T7 attachments; T9 backlinks; T10 field types other than text |
| P2 | O4 milestones; O5 templates from checklists (only from projects) |
| P2 | D3 edit one or all of a series; D6 custom snooze; D7 digests; D10 time zones |
| P2 | V2 group and sort lists; V3 week and year calendar; V4 drag, resize and events; V5 board by project or tag |
| P2 | F3 focus mode and sound; C7 lock screen entry; S3 shrink a slipped task |
| P2 | R6 goals linked to habits; S7 a cue that notifies |
| P3 | O8 spaces; R4 monthly review; R5 suggested day; A3 breakdown help; F8 rewards |
| P3 | S2 estimate factor per tag or project (one overall factor); I3 time by area; V7 dependencies on the timeline |

## Checkpoint: device testing
- [ ] Walk every `[?]` item on a real phone, then `v1.0.0`

## Later, needs a decision or a device
| Feature | Why it waits |
|---|---|
| P7a, P8a sync and end-to-end encryption | Needs a server, which means hosting and the first network permission |
| D8 location reminders | Needs location permission, including in the background |
| C5 voice capture, C6 text recognition | Needs microphone or camera, and an on-device model |
| A4 search by meaning | Needs a bundled language model |
| X7 translations and right-to-left | Needs translators |

## Open decisions
See [`specs/decisions/0002-open-decisions.md`](specs/decisions/0002-open-decisions.md).
