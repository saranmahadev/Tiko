# Tiko UI design

Screens: <https://claude.ai/artifact/FqnUFzhrVv7TbccpjQRJQf> (private to the owner unless shared). Tokens: `lib/design/theme.dart`. Shared pieces: `lib/ui/kit.dart`, `lib/tasks/task_card.dart`.

## Principles

| Principle | In practice |
|---|---|
| One way to do each thing | One add sheet, one task screen, one move sheet |
| Recognition over recall | Tap when, reminder, list and priority; no typed syntax |
| Show only what is needed | Four places and add: Today, Plan, Add, Lists, Search |
| User control | Undo after every change; trash; restore asks first |
| Accessibility | Text contrast 4.5:1, targets 48 dp, large text reflows, no colour-only meaning |
| Kind language | "Catch up", not blame |

## Colour

Monochrome. Light: Soft White page, white cards, Ink Black hero and nav. Dark: `#0C0C0C` page, `#181818` cards, `#242424` hero and nav, white primary actions. The `Tone` theme extension carries these, so screens never name a colour. Medium Gray never carries text on a light background.

## Screens

| Screen | What it holds |
|---|---|
| Welcome | Name, moving rows of features, samples, Start |
| Today | Progress, overdue card, to do, finished |
| Add | Sheet: title, then when, reminder, list, priority |
| Task | Title, when, reminder, repeat, list, priority, steps, notes, files |
| Plan | Week strip and list, or month; Plan my day |
| Catch up | One overdue task at a time, or all to today |
| Lists | Inbox, my lists, Someday, Completed, Trash |
| List | Its tasks; long press to select several |
| Search | Words and filter chips |
| Settings | Reminders, look and feel, privacy and data |
| Backup, App lock, PIN pad | Data ownership and locking |
