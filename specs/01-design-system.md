# Tiko UI design

Screens: <https://claude.ai/artifact/S5rs3SAhWRTk4HYFG5xqwr> (private to the owner unless shared). Theme tokens for Flutter: `lib/design/theme.dart`.

## Entry: guided, not parsed

- **Guided** (default): "I need to ___ [when?] for [duration?] in [project?] as [priority?]". Tapping a slot shows its choices; choosing one moves to the next. Only the title is required.
- **Quick forms:** Bill, Errand, Call, Habit and Task, each asking only what it needs. Editable.
- **All fields:** one tap further, for start and deadline dates, repeats and reminders.

## Principles

| Principle | In practice |
|---|---|
| Recognition over recall | Chips and slots instead of typed syntax |
| One primary action | At most one filled button per screen |
| Progressive disclosure | Simple, Standard and Power modes |
| Visible system status | Capacity, sync and recording states are shown |
| User control | Undo, history, restore and close |
| Error prevention | Pickers over free text; preview before import |
| Reachability | Frequent actions in the lower third |
| Accessibility | Text contrast 4.5:1, targets 44 to 48 dp, no color-only meaning |
| Kind language | "Fresh start", never "Overdue!" |

Sources: [NN/g on cognitive load](https://nngroup.com/articles/4-principles-reduce-cognitive-load), [Android touch targets](https://support.google.com/accessibility/android/answer/7101858), [forms over chat](https://uxplanet.org/ai-chat-or-not-if-its-a-form-it-should-stay-a-form-0294c59332d6).

## Color use

| Token | Hex | Use |
|---|---|---|
| Ink Black | #111111 | Text, primary actions, selected |
| Slate Gray | #666666 | Secondary text, checkbox edges |
| Medium Gray | #A3A3A3 | Input edges, decoration, disabled; secondary text in dark theme only |
| Light Gray | #EAEAEA | Dividers, tracks |
| Soft White | #F7F7F7 | Cards |
| Pure White | #FFFFFF | Background |

Medium Gray is about 2.5:1 on white, so it never carries text on light backgrounds. It is also below the 3:1 wanted for control edges: the High contrast theme should use Slate Gray for input edges.

## Flutter mapping

| Design | Flutter |
|---|---|
| Bottom bar with raised add button | Custom `NavigationBar` plus `FloatingActionButton`; `NavigationRail` on wide screens |
| Sheets (entry, stuck task) | `showModalBottomSheet` with `isScrollControlled` |
| Chips | `ChoiceChip`, `FilterChip` |
| Task row | Custom widget in `Dismissible` for swipes |
| Capacity bar | `LinearProgressIndicator` |
| Board | `ReorderableListView` columns with `Draggable` |
| Wide layout | `LayoutBuilder`: under 600 one pane, 600 to 1040 two, above three |

Lists scroll in the app; the mockups show the first screenful. Bundle Manrope as an asset so the app never fetches fonts.

## Screen inventory

Feature IDs refer to `00-product.md`.

### Foundations

| Screen | Features |
|---|---|
| Design system | X3, X4 |
| UX principles | Principles |

### Start

| Screen | Features |
|---|---|
| Welcome | K2 |
| Choose a mode | X5, X6 |
| Learn by doing | X6, X2 |
| Nothing planned | V1 |

### Capture

| Screen | Features |
|---|---|
| Guided entry | C1, C2, X1 |
| Quick form | C1, C2 |
| All task fields | T3, T5, T6, D1, S4 |
| Add many at once | C4, C8 |
| Voice capture | C5 |
| Photo and scan | C6, T7 |
| Home and lock screen | C7 |

### Daily

| Screen | Features |
|---|---|
| Today | V1, S1, T11, X2, X3 |
| Upcoming | V1, D9 |
| Inbox | C3 |
| Search and commands | O10, A4 |
| Areas and projects | O1, O7, O8 |
| Everything else | X5 |

### Tasks and projects

| Screen | Features |
|---|---|
| Task detail | T1, T2, T4, T7, T8, T9, T11, T12 |
| Repeat rules | D2, D3 |
| Reminders | D4, D5, D6, D8, D10 |
| Custom fields | T10 |
| History and undo | T13, K3 |
| Project | O2, O3, O4, T2 |
| New project | O1, O2, O8 |
| Templates and quick forms | O5, C2 |
| Smart filters | O6, V2, T4 |
| Select several | O9 |
| Someday shelf | O7 |

### Views

| Screen | Features |
|---|---|
| Month | V3 |
| Time blocking | V4, R5, S1 |
| Kanban board | V5, O9 |
| Eisenhower matrix | V6 |
| All views | V2, V3 |
| Timeline | V7, T8 |
| Table view | V8 |
| One thing | V9 |

### Planning and review

| Screen | Features |
|---|---|
| Morning plan | R1, S1, S2 |
| Fresh Start | S3 |
| What now? | S5, T6 |
| Unstick | S6, A3 |
| If-then plan | S7 |
| Low-energy day | R7 |
| Daily shutdown | R2, F7 |
| Weekly review | R3, R4 |
| Goals | R6, R4 |

### Focus and habits

| Screen | Features |
|---|---|
| Focus timer | F1, F2, F3 |
| Habits and routines | F4, F5, F6 |
| Habit detail | F5, F8 |
| New habit | F4, F5 |
| Routine runner | F6, F3 |
| Journal | F7 |

### Insight

| Screen | Features |
|---|---|
| Insights | I2, I3, I4 |
| Estimates and best hours | S2, I4, I5 |
| Completion log | I1 |
| Life timeline | S8 |
| Year in review | I6 |

### Settings and data

| Screen | Features |
|---|---|
| Settings | X5 |
| Appearance and accessibility | X3, X4, F8 |
| Gestures and keyboard | X1, X2 |
| Mode and language | X7, X5 |
| Notifications and quiet hours | D7, K9 |
| On-device intelligence | A1, A2, A3, A4 |
| Sync and privacy | K1, K2, K7, K8 |
| Import and export | K4, K5 |
| Trash and backups | K3, K6 |
| App lock | K9 |

### Large screens

| Screen | Features |
|---|---|
| Desktop and tablet | X1, V4 |
| Today, dark theme | X3 |
