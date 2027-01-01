# Store and site

| What | Where | Made by |
|---|---|---|
| Listing texts and Play Console answers | `listing.md` | by hand |
| Feature graphic, icon | `feature-graphic.png`, `icon-512.png` | `node design/store/render.cjs` |
| Phone screenshots | `screenshots/` | `SHOTS=build/shots flutter test --run-skipped --tags shots test/store/shots_test.dart`, then copied from `build/shots/store` |
| Site and privacy policy | `site/` | by hand; plain files |

`test/store/site_test.dart` checks sizes, lengths, links and that the policy covers every permission.

## Putting the site online

The app and the listing link to `https://tiko.saranmahadev.in/privacy.html`, so this comes before the first upload to Play.

1. In your Firebase project, Hosting, add a site named `tiko-saranmahadev`. If the name is taken, pick another and put it in `firebase.json`.
2. On that site, add the custom domain `tiko.saranmahadev.in` and create the DNS records Firebase shows.
3. In this repository's Settings, Secrets and variables, Actions: add the variable `FIREBASE_PROJECT_ID` and the secret `FIREBASE_SERVICE_ACCOUNT` (a service account JSON key with the Firebase Hosting Admin role).
4. Merge to `master`. The **Site** workflow deploys on every change to `site/`.

## The bundle for Play

The manual **Release build** workflow makes `app-release.aab`, signed with the key in the repository secrets. Upload that file in Play Console and keep Play App Signing on. Raise the number after `+` in `pubspec.yaml` for every upload.
