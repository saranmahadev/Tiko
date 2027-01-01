# Roadmap

Built test-first (see [PROCESS.md](PROCESS.md)). What the app does is in [`specs/features/`](specs/features); past releases are in [CHANGELOG.md](CHANGELOG.md).

## Before the first public release
- [ ] Walk every `[?]` criterion on a real phone
- [ ] Make the release signing key and keep a copy (README, Signing)
- [x] Settle the application id and licence ([decisions](specs/decisions/0002-open-decisions.md)); the id cannot change once published
- [x] Write the store listing and a privacy statement ([`docs/store`](docs/store/README.md))
- [ ] Set up the Firebase site for tiko.saranmahadev.in, then the Play Console forms and the closed test

## Later, needs a decision or a device
| Feature | Why it waits |
|---|---|
| Sync and end-to-end encryption | Needs a server, which means hosting and the first network permission |
| Location reminders | Needs location permission, including in the background |
| Voice capture, text recognition | Needs microphone or camera, and an on-device model |
| Translations, date formats, right-to-left | Needs translators |
| Attachments in JSON, CSV, Markdown and ICS export | Those formats hold text; attachments are in the encrypted backup |
