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

1. DNS for `saranmahadev.in`: a `CNAME` record, `tiko` to `saranmahadev.github.io`.
2. Repository Settings, Pages: Source "GitHub Actions", Custom domain `tiko.saranmahadev.in`, then Enforce HTTPS when the certificate is ready.
3. Merge to `master`, which runs the **Site** workflow.

With GitHub Actions as the source, GitHub reads the domain from Settings; `site/CNAME` only records it.

## The bundle for Play

The manual **Release build** workflow makes `app-release.aab`, signed with the key in the repository secrets. Upload that file in Play Console and keep Play App Signing on. Raise the number after `+` in `pubspec.yaml` for every upload.
