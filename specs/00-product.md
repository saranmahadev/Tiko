# Tiko: research and feature set

Personal task management that is complete in itself. No third-party integrations, one user, your data.

Draft 2, 28 December 2026. Research and the original feature set. Version 2.0 deliberately dropped much of it; see [`features/simple.md`](features/simple.md) for what the app does now.

## The short version

- **Position:** the task manager that tells you the truth about your day, never punishes you for being behind, and cannot be taken away.
- **Timing:** Microsoft has announced that To Do stops working on 30 June 2027, with no Microsoft replacement for personal accounts. A good importer reaches people who have to move anyway.
- **Shape:** every feature below, revealed gradually. A new user sees a list; depth appears when asked for.
- **Plan:** three releases. P1 is a daily driver, P2 adds planning and focus, P3 adds insight and on-device intelligence.
- **Honest limit:** "has everything" will not beat the incumbents. Capacity-aware planning, guilt-free recovery and full ownership can. Those come first.

## What exists today

| App | Does well | Falls short for a solo user |
|---|---|---|
| Todoist | Fast capture, filters, cross-platform | Small free plan; calendar view is paid; reviewers report no dependencies, habits, time tracking or capacity planning |
| TickTick | Widest feature set: calendar, habits, Pomodoro | Much is Premium; reviewers find it crowded and some report lag |
| Things 3 | Calm, polished design; start dates | Apple only; no web app; slow feature development |
| OmniFocus | Deep GTD, defer dates, encrypted sync | Apple only; steep setup |
| Microsoft To Do | Simple and free | Being retired on 30 June 2027 |
| Apple Reminders | Location reminders, built in | No Windows or Android app |
| Google Tasks | Minimal and free | No priorities, tags or filters; repeat limits |
| Sunsama | Deliberate daily planning ritual | No free plan; mobile app is criticised; you do the planning |
| Motion | Auto-scheduling | Expensive; reviewers report slow mobile app and sync problems |
| Akiflow | Keyboard command bar | Price; export and mobile limits |
| Structured, Tiimo | Visual day timeline, friendly to ADHD users | Planner first, light task management; Tiimo users report unreliable notifications |
| Super Productivity | Free, open source, local-first, time tracking, no account | Learning curve. This is the closest existing app to Tiko's principles |

Most of this comes from third-party reviews, several with affiliate or vendor interests. Prices and limits change often, so none are relied on here.

## Gaps worth owning

| Gap | What happens today | Tiko's answer |
|---|---|---|
| Lists ignore time | You can put 14 hours of work on one day and nothing objects | A daily capacity budget built from your estimates and your real history |
| Estimates stay wrong | People predict completion times optimistically (the planning fallacy) | Learns your estimate-to-actual ratio and shows a corrected figure |
| Falling behind feels like failure | Red overdue piles; people abandon the app | No shame states: a calm re-plan flow and a separate, rare hard deadline |
| One date means everything | "Due" is used for both intention and obligation | Three dates: start, planned, deadline |
| Backlogs rot | Old tasks accumulate forever | Aging, review queues and a Someday shelf |
| Vague tasks stall | A task like "sort taxes" sits for months | Stuck detection, next-step prompts and if-then plans |
| Tools are fragmented | Tasks, habits, focus and journal live in separate apps | One model: all of them are items on one timeline |
| Ownership is weak | Paywalled views, forced accounts, products retired | Works offline without an account, full export, no lock-in |

Making specific plans has research behind it. Masicampo and Baumeister (2011) found that planning an unfinished goal removed its intrusive effect on other work. A meta-analysis of 94 studies (Gollwitzer and Sheeran, 2006) found if-then plans helped people reach goals (d = 0.65).

## Principles

1. **Capture in under three seconds.** From anywhere in the app or the device.
2. **Offline is the normal state.** Every action works with no network.
3. **Simple by default.** Advanced features stay hidden until switched on.
4. **No guilt.** The app describes and offers options; it never scolds.
5. **Everything is reversible.** Undo and history for every change.
6. **Self-contained.** No third-party accounts, services, analytics or ads.
7. **Explain yourself.** Any suggestion shows why it was made.

## Signature features

These are what make Tiko different. Everything after this section is needed to be a credible full suite.

| ID | Feature | What it does | Phase |
|---|---|---|---|
| S1 | Honest Day | Meter of planned time against available time; warns before you overcommit | P2 |
| S2 | Reality Factor | Corrects your estimates from your own timed history, per tag or project | P3 |
| S3 | Fresh Start | One screen to move, shrink, park or drop everything that slipped | P1 |
| S4 | Three dates | Start (hidden until then), planned (your intention), deadline (real consequence) | P1 |
| S5 | What now? | Picks a task for your free minutes, energy and context, with reasons | P2 |
| S6 | Unstick | Spots repeatedly postponed tasks and offers to split, rewrite or delete | P2 |
| S7 | If-then plans | "When I finish lunch, I will call the bank" attached to a task, with a cue | P2 |
| S8 | Life Timeline | Tasks, habits, events, focus sessions and notes on one timeline | P3 |

## Full feature set

### Capture

| ID | Feature | What it does | Phase |
|---|---|---|---|
| C1 | Quick add | Global shortcut and button, available on every screen | P1 |
| C2 | Guided entry and quick forms | A sentence with tappable slots (when, how long, where, priority), or a short form for bills, errands, calls and habits. No syntax to learn | P1 |
| C3 | Inbox | Unsorted landing place with one-key triage | P1 |
| C4 | Bulk paste | Paste many lines, get many tasks and subtasks | P1 |
| C5 | Voice capture | Record and transcribe on device; keeps the audio | P3 |
| C6 | Photo and scan capture | Attach a photo; optional on-device text recognition | P3 |
| C7 | OS entry points | Home-screen widget, app shortcuts, share sheet, lock screen | P2 |
| C8 | Brain dump mode | Distraction-free rapid entry, sort afterwards | P2 |

### Task anatomy

| ID | Feature | What it does | Phase |
|---|---|---|---|
| T1 | Title and rich notes | Markdown, links, code, inline checklists | P1 |
| T2 | Subtasks | Unlimited nesting, progress roll-up | P1 |
| T3 | Priority | Four levels plus manual ordering | P1 |
| T4 | Tags | Nestable, coloured, combinable | P1 |
| T5 | Duration estimate | Feeds capacity and suggestions | P1 |
| T6 | Energy and context | High or low energy; home, desk, errand, phone | P2 |
| T7 | Attachments | Files, images, audio, stored with your data | P2 |
| T8 | Dependencies | Blocked-by links; blocked tasks stay out of Today | P2 |
| T9 | Task links and backlinks | Reference one task or note from another | P2 |
| T10 | Custom fields | Text, number, date, choice | P3 |
| T11 | Status | Open, doing, waiting, done, dropped | P1 |
| T12 | Waiting for | Who or what you await, with a follow-up date | P2 |
| T13 | Activity history | Every change, restorable | P2 |

### Organisation

| ID | Feature | What it does | Phase |
|---|---|---|---|
| O1 | Areas, projects, sections | Life area, then project, then section; no count limits | P1 |
| O2 | Project notes and outcome | What done looks like, reference material | P2 |
| O3 | Sequential projects | Only the next action is shown | P2 |
| O4 | Milestones | Checkpoints with progress | P2 |
| O5 | Templates | Reusable projects and checklists with relative dates | P2 |
| O6 | Smart filters | Query builder and text query language, saved as views | P2 |
| O7 | Someday and archive | Out of sight, searchable | P1 |
| O8 | Spaces | Separate work and personal with their own settings | P3 |
| O9 | Bulk edit and drag and drop | Multi-select any field; reorder anywhere | P1 |
| O10 | Global search and command palette | Instant full-text search; every action by keyboard | P1 |

### Dates, repeats and reminders

| ID | Feature | What it does | Phase |
|---|---|---|---|
| D1 | Flexible dates | Date, date-time, or fuzzy ("this week", "March") | P1 |
| D2 | Recurrence | Fixed schedule or after completion; "last Friday" rules | P1 |
| D3 | Repeat control | Skip, pause, edit one or all, end after N | P2 |
| D4 | Multiple reminders | Absolute or relative to planned date or deadline | P1 |
| D5 | Persistent reminders | Repeats until acknowledged, for the few that matter | P2 |
| D6 | Snooze | One tap: later today, tonight, next week, custom | P1 |
| D7 | Quiet hours and digests | Batch notifications; morning and evening summary | P2 |
| D8 | Location reminders | Geofences evaluated on device (native mobile only) | P3 |
| D9 | Countdowns | Days until birthdays, renewals, exams | P2 |
| D10 | Time zones | Floating or fixed per task | P2 |

### Views

| ID | Feature | What it does | Phase |
|---|---|---|---|
| V1 | Today and Upcoming | Today, evening section, rolling agenda | P1 |
| V2 | List | Group and sort by any field | P1 |
| V3 | Calendar | Day, week, month, year, built in | P2 |
| V4 | Time blocking | Drag tasks onto the day; resize; private events | P2 |
| V5 | Kanban board | Columns by section, status or tag | P2 |
| V6 | Eisenhower matrix | Urgent against important | P2 |
| V7 | Timeline | Gantt-style, with dependencies | P3 |
| V8 | Table | Spreadsheet-style bulk work | P3 |
| V9 | One thing | A single task, nothing else on screen | P2 |

### Planning and review

| ID | Feature | What it does | Phase |
|---|---|---|---|
| R1 | Morning plan | Two-minute guided pick from candidates, within capacity | P2 |
| R2 | Daily shutdown | Close out, roll forward, one line of reflection | P2 |
| R3 | Weekly review | Inbox, stalled projects, waiting items, someday | P2 |
| R4 | Monthly and yearly review | Accomplishments and direction | P3 |
| R5 | Suggested day | Proposes time blocks; you accept or edit | P3 |
| R6 | Goals | Goals linked to projects and habits, with progress | P3 |
| R7 | Low-energy day | One tap shrinks the day to essentials and light tasks | P2 |

### Focus, habits and wellbeing

| ID | Feature | What it does | Phase |
|---|---|---|---|
| F1 | Focus timer | Pomodoro, custom intervals or stopwatch, tied to a task | P2 |
| F2 | Time tracking | Automatic from focus sessions, plus manual edits | P2 |
| F3 | Focus mode | Hides everything else; optional ambient sound | P2 |
| F4 | Habits | Yes/no, count or duration; flexible frequency | P2 |
| F5 | Forgiving streaks | Rest days and completion rate instead of all-or-nothing | P2 |
| F6 | Routines | Ordered steps with timers for morning or evening | P2 |
| F7 | Journal | Daily notes linked to what you did; mood optional | P3 |
| F8 | Optional rewards | Quiet celebrations and milestones; off by default | P3 |

### Insight

| ID | Feature | What it does | Phase |
|---|---|---|---|
| I1 | Completion log | Searchable record of everything done | P1 |
| I2 | Trends | Added against completed, so backlog growth is visible | P3 |
| I3 | Time reports | Where time went by area and project | P3 |
| I4 | Estimate accuracy | How your guesses compare with reality | P3 |
| I5 | Best hours | When you actually finish demanding work | P3 |
| I6 | Year in review | A private summary | P3 |

### On-device intelligence

Optional, off until enabled, and nothing leaves the device.

| ID | Feature | What it does | Phase |
|---|---|---|---|
| A1 | Smart defaults | Suggests project, tags and duration from your history | P3 |
| A2 | Duplicate detection | Catches tasks you already wrote down | P3 |
| A3 | Breakdown help | Suggests subtasks from your similar past projects and templates | P3 |
| A4 | Semantic search | Find by meaning, not only by words | P3 |

### Experience and accessibility

| ID | Feature | What it does | Phase |
|---|---|---|---|
| X1 | Keyboard first | Full control without a mouse; remappable | P1 |
| X2 | Touch gestures | Configurable swipes | P1 |
| X3 | Themes and density | Light, dark, high contrast, compact or roomy | P1 |
| X4 | Accessibility | WCAG 2.2 AA, screen readers, reduced motion, dyslexia-friendly font | P1 |
| X5 | Progressive modes | Simple, Standard and Power presets | P2 |
| X6 | Onboarding | Learn by doing with removable sample tasks | P1 |
| X7 | Localisation | Languages, date formats, week start, right-to-left | P3 |

### Data, sync and privacy

| ID | Feature | What it does | Phase |
|---|---|---|---|
| K1 | Local-first storage | Your device holds the primary copy | P1 |
| K2 | No account required | Sign-up only if you want sync | P1 |
| K3 | Undo, trash and recovery | 30-day trash; undo everywhere | P1 |
| K4 | Full export | JSON, CSV, Markdown, ICS, attachments included | P1 |
| K5 | Importers | Files from Microsoft To Do, Todoist, TickTick, Things, plain CSV | P1 |
| K6 | Automatic backups | Scheduled local snapshots with restore | P1 |
| K7 | Own-device sync | Your devices only, through Tiko's own server, self-hostable | P2 |
| K8 | End-to-end encryption | The server cannot read your tasks | P2 |
| K9 | App lock | Passcode or biometrics; hide notification text | P2 |

## Releases

| Phase | Theme | You can |
|---|---|---|
| P1 | Daily driver | Capture, organise, repeat, remind, search, recover from slippage, import and export, all offline |
| P2 | Plan and focus | Plan within capacity, time block, focus, build habits, review, sync devices |
| P3 | Insight | Learn from your history, see the life timeline, use on-device assistance |

## Quality bar

- Open to usable in under 1 second; any action responds in under 100 ms.
- Smooth with 50,000 tasks.
- No data loss: every sync conflict is kept and recoverable.
- A reminder that cannot be guaranteed on a platform says so in the app.

## Out of scope

- Collaboration, assignment, sharing and comments.
- Third-party integrations: email, Google or Outlook calendar, Slack, Zapier, cloud AI.
- Ads, tracking and engagement tricks.

Dropping calendar integration has a real cost: meetings must be entered in Tiko for capacity to be accurate. A one-time ICS file import softens this without creating a connection.

## Suggested build approach

A local-first web app (installable PWA) with TypeScript and an embedded database, then thin native wrappers for reliable notifications, widgets and location. Web-only apps cannot guarantee scheduled reminders on every platform, so native wrappers are needed before reminders can be trusted on mobile. Even then, iOS and Android deliver through operating-system services.

## Decisions for you

1. **Platforms first:** web only, or web plus Android or iOS from P1? Recommended: web first, Android wrapper next.
2. **Sync:** single device in P1 with sync in P2 (recommended), or sync from the start?
3. **Import and export files:** recommended to allow, as they are one-time file transfers and not integrations.
4. **Audience:** only you, or a product for others? It changes onboarding, hosting and support.

## Sources

- [Todoist review, rytepad](https://rytepad.com/todoist-review/)
- [TickTick review, rytepad](https://rytepad.com/ticktick-review/)
- [TickTick review, besttodoapps](https://besttodoapps.com/reviews/ticktick)
- [Things 3 review, lifestack](https://lifestack.ai/blog/things-3-review)
- [OmniFocus review, besttodoapps](https://besttodoapps.com/reviews/omnifocus)
- [Microsoft To Do retirement, Thurrott](https://www.thurrott.com/cloud/344071/microsoft-will-retire-its-to-do-app-on-in-june-2027)
- [Microsoft To Do retirement, The Register](https://www.theregister.com/personal-tech/2026/11/19/microsoft-to-do-will-soon-become-microsoft-done/5310973)
- [Google Tasks alternatives](https://saybriefly.com/google-tasks-alternatives)
- [Akiflow reviews, Capterra](https://www.capterra.com/p/232035/Akiflow/reviews/)
- [ADHD planner apps, TilTaken](https://www.tiltaken.com/articles/adhd-planner-apps-honest-review)
- [ADHD task app shame cycle, TaskFade](https://www.taskfade.com/blog/adhd-shame-cycle-task-apps)
- [Super Productivity, MakeUseOf](https://www.makeuseof.com/super-productivity-free-no-tracking-todo-app/)
- [Masicampo and Baumeister 2011](https://pubmed.ncbi.nlm.nih.gov/21688924/)
- [Implementation intentions, National Cancer Institute](https://cancercontrol.cancer.gov/brp/research/constructs/implementation-intentions)
- [Planning fallacy](https://www.wikipedia.org/wiki/Planning_fallacy)
