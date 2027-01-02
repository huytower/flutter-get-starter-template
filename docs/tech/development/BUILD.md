# Build and release

The normal release path is CI: a push to `qltc` builds and uploads both apps (Android to Google Play alpha, iOS to
TestFlight). See `docs/CICD_SETUP.md`. This page covers versioning and building by hand when CI is not an option.

Only the `prod` flavor exists. Every build needs `env/prod.json` (copy of `env/prod.example.json`, see
`CONFIG_ENV.md`) and the Firebase config files (`melos run setup:firebase`).

## Versioning

`pubspec.yaml` (`version: <name>+<build>`, e.g. `2.1.1+250`) is the single source of truth for the version
**name and build number on both platforms**, locally and in CI. In that example, Android ships
`versionName=2.1.1`, `versionCode=250`, and iOS ships version `2.1.1`, build `250`.
Both Fastlane lanes use `tool/release_version.dart` to read and validate the same manifest, then pass that
identity to Flutter and the encrypted symbols archive. iOS reads the name through `$(FLUTTER_BUILD_NAME)`
in `ios/Runner/Info.plist`; do not set a separate version in Xcode.

Once App Store Connect approves a version, it accepts no more uploads under that name (errors `90186` / `90062`):
raise the `<name>` (e.g. `1.0.0` -> `1.0.1`) before the next push to `qltc`.

| Build path | Build number used |
|---|---|
| Local, Android and iOS | the `+<build>` in `pubspec.yaml`. Android Studio reads it directly; Flutter generates the iOS settings. Never edit generated local properties or Xcode settings by hand |
| CI or Fastlane, Android and iOS | exactly the same `+<build>` in `pubspec.yaml`; no workflow-run formula, environment override or TestFlight auto-increment |

Google Play rejects a `versionCode` that is not higher than every code uploaded before
(`Version code X has already been used`), even if that release was never published.

Before each release, check the highest used build on both stores and choose one shared integer greater than
both. Commit that value in `pubspec.yaml` once. A fresh project can start at `1.0.0+1`; existing projects must
not reset their store history. Re-running the same commit keeps its identity: retry only the platform that
failed to upload, or bump the shared build before shipping another pair. Never let one lane silently pick
a different number. The old Android offset and independent TestFlight numbering have been removed.

## Android, by hand

1. Bump `version:` in `pubspec.yaml`.
2. Check that the release keystore matches the upload key in Play Console (Setup -> App signing -> Upload key
   certificate), otherwise the upload is rejected:
   `keytool -list -v -keystore android/app/release.jks -alias release`
3. Build the bundle:
   `flutter build appbundle --release --flavor prod --dart-define-from-file=env/prod.json`
   -> `build/app/outputs/bundle/prodRelease/app-prod-release.aab`
4. Check the version before uploading:
   `Select-String build/app/intermediates/manifest_merge_blame_file/prodRelease/processProdReleaseMainManifest/manifest-merger-blame-prod-release-report.txt -Pattern "versionCode|versionName"`
5. In Google Play Console, create a release and upload `app-prod-release.aab`.

Or run the same lane CI uses (builds and uploads to the alpha track):
`cd android && bundle exec fastlane build_release flavor:prod`

## iOS, by hand (macOS)

Run the lane CI uses. It reads the shared version from `pubspec.yaml`, signs with the App Store profile and uploads to
TestFlight; it needs the App Store Connect API key and certificate described in `docs/CICD_SETUP.md`:

`cd ios && bundle exec fastlane beta flavor:prod`

Without Fastlane: bump `version:` in `pubspec.yaml`, run
`flutter build ipa --release --flavor prod --dart-define-from-file=env/prod.json`,
then upload the IPA with Xcode Organizer or Transporter and check it in App Store Connect -> TestFlight.
