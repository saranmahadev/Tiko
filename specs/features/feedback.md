# Sound and haptics

Purpose: Short, quiet confirmation of what happened. Original sounds made by `tool/make_sounds.py`.

- [x] FBK-1 Every cue has a sound and a touch pattern
- [x] FBK-2 Actions play their cue
- [x] FBK-3 Sound and haptics can be turned off separately
- [x] FBK-4 No sounds during quiet hours
- [x] FBK-5 Sounds are short, quiet files generated in the repository
- [?] FBK-6 Sounds and haptics feel right on a phone, and follow silent mode

## Cues
| Cue | When | Sound | Touch |
|---|---|---|---|
| tap | choosing a chip, tab or switch | none | selection tick |
| add | a task or list is created | soft rising blip | light |
| complete | a task is done | two rising notes | confirm |
| allDone | the last task of today is done | three rising notes | confirm |
| delete | something goes to the trash | low falling note | heavy |
| undo | a step is taken back | falling blip | light |
| pick | a drag starts | none | long press |
| drop | a drag ends | soft tick | light |
| snooze | a task is put off | soft falling pair | light |
| start | a focus session or routine starts | single note | light |
| finish | a timer reaches zero, or a routine ends | bell | confirm |
| error | wrong PIN, failed restore | two low notes | reject |

Rules: nothing plays for scrolling or typing; sounds follow the phone's volume and silent mode; haptics follow the system touch-feedback setting.

`start` and `finish` are unused since 2.0 removed focus and routines.
