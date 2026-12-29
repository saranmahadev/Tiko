# Storage

Purpose: everything stays on the phone, encrypted, and nothing is half saved.

- [x] STO-1 The database cannot be opened or read without its key
- [x] STO-2 The key is made once and a damaged key is never replaced
- [x] STO-3 Records survive reopening, and 50,000 load quickly
- [x] STO-4 One action is one undo step, and undo takes back only what its message said
- [x] STO-5 An action that fails leaves nothing behind
- [x] STO-6 Weeks of random use keep the data whole
- [x] STO-7 With 10,000 tasks, what screens ask and what bulk actions do stays quick
- [x] STO-8 Slow key work and large encryption run off the UI thread and still work
- [x] STO-9 A write that fails, including an undo, leaves memory and database as they were
- [x] STO-10 A change written by the background copy is read by the open app
