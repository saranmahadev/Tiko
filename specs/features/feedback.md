# Sound and haptics

Purpose: short, quiet confirmation of what happened. Original sounds made by `tool/make_sounds.py`.

- [x] FBK-1 Every cue has a touch pattern, and all but the selection tick a sound
- [x] FBK-2 Actions play their cue
- [x] FBK-3 Sound and haptics can be turned off separately
- [x] FBK-4 No sounds during quiet hours
- [x] FBK-5 Sounds are short, quiet files generated in the repository
- [?] FBK-6 Sounds and haptics feel right on a phone, and follow silent mode

## Cues
| Cue | When | Sound | Touch |
|---|---|---|---|
| tap | choosing a tab, chip or switch | none | selection tick |
| add | a task or list is created, or a task recovered | soft rising blip | light |
| complete | a task is done | two rising notes | confirm |
| allDone | the last task of today is done | three rising notes | confirm |
| delete | a task, list or file is removed | low falling note | heavy |
| undo | a step is taken back | falling blip | light |
| drop | a task is moved to a day | soft tick | light |
| snooze | a task is put in Someday | soft falling pair | light |
| error | wrong PIN, failed restore | two low notes | reject |

Rules: nothing plays for scrolling or typing; sounds follow the phone's volume and silent mode; haptics follow the system touch-feedback setting.
