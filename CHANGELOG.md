# Changelog

Each roadmap phase is a release. Built on 28 December 2026; none has been tried on a phone yet.

## 1.0.0

The first release of Tiko.

- Today, a week plan, lists, Someday and a calm way to catch up on late tasks.
- Reminders, repeating tasks, steps, notes and attached files.
- Eight home screen widgets.
- Import from other to-do apps, export, and encrypted backups.
- High contrast, large text and a dyslexia-friendly font. No internet permission.

## Before 1.0.0

Development history, kept for reference.

### Toward 1.0.0
- The app ID is now `in.saranmahadev.tiko`. An earlier install counts as a different app: back up in it, install the new one and restore. Licensed under MIT. The site is hosted on Firebase.
- Settings links to the privacy policy and lists open-source licences.
- A site and the Google Play listing, images and bundle build.

### 2.2.0 Widgets
- Eight home screen widgets replace the text box: Today, One list, Week, Next up, Left today, Quick add, Overdue and Add, in light and dark.
- Tasks can be ticked, and late ones moved to today, from the home screen without opening Tiko.
- Widgets turn over at midnight. With a PIN set they show counts only, and what they hold is now encrypted.

### 2.1.0 Stabilised
A clean-up and hardening pass before a public release.
- Removed all that 2.0 left behind: edit history, the stored records and code of removed features, and unused sounds.
- A task now has one date and one reminder.
- Screens stay quick with thousands of tasks; unlocking and backups no longer pause the app.
- Daily snapshots keep one copy of each attachment instead of one per snapshot.
- Sounds now play when a list is deleted or a task recovered.
- Fixed: a backup with large attachments could be saved but not restored. Attachments now total at most 50 MB, and backup files are about a third smaller. Backups made by 2.0.0 and earlier cannot be opened.
- Fixed: a repeating task finished late now moves to its next date after today.
- Fixed: picking a date for an overdue task, and typed notes lost by a stray tap.
- Fixed: a failed write could leave the screen showing what was not saved.
- Tiko says when a reminder cannot ring, and reminders return after an app update.
- The wait after wrong PINs survives a restart, and locking clears messages that name tasks.
- Phone-to-phone transfer no longer copies data the new phone could not open.
- Deleting a list can be undone.
- Today turns over at midnight, and a restore on a full phone says why it stopped.

### 2.0.0 Simpler
- New screens: a floating bar for Today, Plan, Add, Lists and Search.
- One way to add a task; the quick and guided forms are gone.
- One screen to see and change a task.
- Plan is one week list with a month view; Plan my day and Catch up are single screens.
- A welcome screen with moving rows of features.
- A layered dark theme and a number pad for the PIN.
- A new logo in the style of Moment's: a tick ringed by five dots on a pane of glass, on the icon, launch screen and welcome.
- Removed: focus, habits, routines, journal, insights, goals, reviews, board, matrix, timeline, table, time blocking, events, countdowns, templates, saved views, custom fields, sections, milestones, tags, estimates, spaces, command palette, bulk add, rewards, keyboard shortcuts, custom swipes, compact lists, week start and snooze options. Their data stays in the database and in backups.

### 1.0.0 First stable release
From a walkthrough as a first-time user.
- A task added from Today now shows on Today, and every "Added" message says where it went.
- Unfinished tasks from earlier days stay on Today, with one tap to move them all.
- Restore asks first, says what it replaces and keeps a copy of what was there.
- Import refuses files it cannot read, and reads Tiko's own JSON, CSV and Markdown back.
- Reminders can be set while adding; ones that cannot ring say so.
- Back no longer throws typed text away without asking. The backup passphrase is typed twice.
- Destructive single taps removed; turning the PIN off asks for it; Undo only undoes what it names.
- No overflow on small phones with large text, plainer wording, a shorter Simple mode.
- One-time offers of a daily summary and a monthly backup.
- A step that changed nothing no longer offers to undo an earlier one.
- The focus timer rings even when its screen is closed.
- Journal, reviews, new habits and routines no longer lose typed text.
- Fixed a crash when no app on the phone could open or save files.

### 0.14.0 Sound and haptics
Ten original sounds and a touch pattern for every cue: add, done, day clear, delete, undo, drag and drop, snooze, focus start and finish, errors. Each can be turned off; sounds are muted in quiet hours and when the phone is silent.

### 0.13.0 Files and access
Encrypted attachments, daily snapshots (the last seven), changeable keys and swipes, dyslexia-friendly font, contrast and touch-target checks, widget allowed on the lock screen.

### 0.12.0 Depth and insight
Focus mode with a background sound, shrink a slipped task, goals with habits, cues that ring, monthly review, suggested day, quiet rewards, estimate correction by project and tag, time by area, spaces.

### 0.11.0 Dates and views
Custom snooze, change one or all of a repeating task, fixed time zones, morning and evening summaries, All tasks list, week and year calendars, movable time blocks and events, board grouping including sections, choosable week start, tap-to-build filters.

### 0.10.0 Writing and order
Rich notes with checklists and links, drag to reorder, project sections, milestones, typed custom fields, command palette.

### 0.9.0 Android and polish
Onboarding with Simple, Standard and Power modes, settings and appearance, keyboard shortcuts, notifications, today widget, app shortcuts, quick tile, share to Tiko, app icon, CI and release workflow.

### 0.8.0 Data ownership
Encrypted backup and restore, export to JSON, CSV, Markdown and ICS, import from Todoist, TickTick, Microsoft To Do, plain lists and ICS, delete everything, PIN lock and screenshot blocking.

### 0.7.0 Insight
Done against added, time by project, learnt estimate factor, best hours, life timeline, year in review, suggestions and duplicate warning.

### 0.6.0 Focus and habits
Focus timer, time log, habits with rest days, routines, journal.

### 0.5.0 Plan the day
Capacity warning, morning plan, calendar and time blocks, board, matrix, timeline, table and one-thing views, What now, stuck tasks, if-then cues, low-energy day, shutdown, weekly review, goals.

### 0.4.0 Organise and find
Search and query filters, saved views, bulk edit, someday, waiting, templates, sequential and blocked tasks, history, undo, trash, completed log, archived projects.

### 0.3.0 Dates and recovery
Start, planned, deadline and loose dates, repeats, reminders, snooze, quiet hours, Fresh Start, upcoming and countdowns.

### 0.2.0 Tasks and capture
Guided entry, quick forms, brain dump, inbox, task detail, subtasks, projects and areas.

### 0.1.0 Foundation
Monochrome theme, Manrope, encrypted store, shell, no-network check.
