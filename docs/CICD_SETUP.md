# CI/CD Setup Guide (Pro Version)

This guide explains how to set up the automated CI/CD pipeline for this modular Flutter project using **Melos 8.10.0**, **Fastlane**, and **GitHub Actions**.

## Actual environments and verification-only dispatch

The project has local dev/debug builds and production/release through CI/CD.
There is no independent UAT/staging environment. Android prod configuration points
to Firebase `sosachxin`; a debug build using that config still reaches production.
Synthetic destructive backend tests run only on `demo-mobile-ownership` emulators.

The workflow now has a secret-free `backend-check` job: pinned Node 22.24.0,
Java 21, Firebase CLI 15.22.0, lockfile installs, real Auth/Firestore/Functions
emulator tests, read-only migration review and Slack unit tests.
PR compilation and both distribution jobs require quality-check + backend-check.

Manual dispatch defaults to `release=false`: quality/backend verification only,
without native build or store upload. Set `release=true` only for an explicitly
authorized release. Pushes to qltc still publish after the gates; do not push just
to run checks. On 27 December 2026 the user explicitly authorized committing,
pushing qltc and following the release pipeline. Commit `033e416c` was pushed;
[run #205](https://github.com/huytower/flutter-get-starter-template/actions/runs/52112797288)
is the first CI execution of these changes. Backend/quality passed and Android
build 230 reached Play Alpha with its encrypted symbols artifact. iOS stopped
before archive because cloud_functions required Firebase iOS SDK 13.3.0 while
the other locked plugins pinned 13.1.1. The follow-up aligns the FlutterFire
lockfile on 13.3.0; a root test now checks the installed Swift package constraints.
Commit `bf2ec079` then completed
[run #206](https://github.com/huytower/flutter-get-starter-template/actions/runs/52117142646):
quality/backend passed, Android build 231 uploaded to Play Alpha, and signed iOS
build 155 uploaded to App Store Connect/TestFlight. Both encrypted symbol artifacts
were preserved. The first iOS attempt could not acquire a hosted runner; retrying
only iOS completed the same run without publishing Android again.

## Overview

The CI/CD pipeline automatically:

- **Validates**: runs, in order code generation
  (`melos run gen`), linting (`melos run analyze`) and unit tests (`melos run test`) across all workspace packages
  using **Melos 8.10.0**, including root app analysis/tests so release-configuration
  and symbol-archive checks run in CI.
- **Android**:
  - Builds Release AAB and uploads directly to **Google Play Console (Alpha / Closed Testing track)** via Fastlane `upload_to_play_store`.
  - Sets the build number (`versionCode`) to `25 + github.run_number` (at least 26). It overrides the `+N` in
    `pubspec.yaml`, which only applies to local builds (see `docs/tech/development/BUILD.md`).
- **iOS**:
  - Fetches the latest build number from TestFlight via `latest_testflight_build_number` and auto-increments dynamically (`latest + 1`).
  - Auto-imports the `.p12` Distribution Certificate and downloads the App Store Provisioning Profile.
  - Builds Release IPA (Gym) with **manual** signing using the freshly downloaded App Store profile (`signingStyle: "manual"`, `teamID: "46KM345YTJ"`) and uploads directly to **TestFlight** (Pilot).

## P2 compile/signing and symbol custody

PR smoke compilation explicitly sets `ANDROID_COMPILE_ONLY=true` for its build
step. Gradle then ignores local signing properties and creates an unsigned
release bundle. Other invocations require complete signing properties and an
existing keystore; distribution Fastlane rejects compile-only mode. There is no
debug-key fallback.

Both store lanes pin the production entry point and use `--obfuscate` with
`--split-debug-info=build/symbols/android` or `build/symbols/ios`.
The platform symbol directory is cleared before building so stale symbols cannot
be attributed to a new release. Flutter requires the matching symbols to
[symbolicate obfuscated traces](https://docs.flutter.dev/deployment/obfuscate).

Before store upload, Fastlane calls `scripts/archive_release_symbols.sh`.
It records platform, version/build number, app/SDK revisions, artifact SHA-256
and symbol hashes, then creates a GnuPG AES-256 encrypted archive in
`build/symbol-archives/`. Temporary plaintext archive/manifest files are removed;
the original build symbols stay under the ignored build directory. The
passphrase is supplied over stdin, not as a command-line argument.

Local invocation requires Bash, Node, Git, tar, GnuPG and an environment variable
`SYMBOLS_ARCHIVE_PASSWORD` containing one line of at least 32 characters. Use a
random value stored in the team's password/secret manager, separate from any
published archive. Do not put it in app env/dart-defines or commit it.

### CI-verified integration and recovery responsibilities

The user approved all remaining phases on 27 December 2026, including the
previously described encrypted GitHub Actions archive destination. The workflow
now prepares GnuPG, validates the secret and passes it to distribution Fastlane.
The pinned artifact actions preserve encrypted archives with 90-day retention.
The earlier automatic-review rejection was resolved by that explicit approval;
it is not a current local implementation blocker.

The repository is public. Only encrypted archives are configured for export.
After the user confirmed entry, metadata verified that repository secret
`SYMBOLS_ARCHIVE_PASSWORD` exists. A random candidate was generated at the user's
request; the user entered the secret in GitHub and is responsible for retaining
a separate password-manager copy. GitHub's stored value was not read back or
written by the agent. Missing inputs fail the release preflight.
Run #206 verified preflight and real encrypted archive export on both platforms.
This does not verify recovery using the user's separate password-manager copy.

The implemented custody policy is:

- Pass the new `SYMBOLS_ARCHIVE_PASSWORD` GitHub Secret only to the distribution
  jobs, validate it before native build, and ensure GnuPG is available on runners.
- Upload **only** `build/symbol-archives/*.gpg`, never raw symbols, app signing
  material or the passphrase.
- Use pinned `actions/upload-artifact` revision
  `ea165f8d65b6e75b540449e92b4886f43607fa02` (v4.6.2).
- Name artifacts with platform, workflow run and app SHA; keep them for 90 days.
  The encrypted payload manifest identifies the actual Android/iOS build number.
- Preserve encrypted archives even if store upload fails after packaging.
  Run #206 verified export for Android build 231 and iOS build 155.
- Retain a private copy for the support lifetime of each distributed build before
  Actions retention expires. Recovery requires both archive and passphrase;
  GitHub artifact retention is not a permanent backup.

The workflow integration and authorized CI release completed in run #206. The
artifacts expire on 27 March 2027 under the 90-day policy. Permanent archive
custody, real-key recovery and crash symbolication still require separate evidence;
see [OWASP verification](OWASP_INDEPENDENT_VERIFICATION.md).

For an authorized local recovery, download the matching encrypted archive,
run `gpg --output symbols.tar.gz --decrypt <archive>.gpg` (interactive passphrase),
extract it into a private directory and select the architecture's symbols file.
Then use `flutter symbolize -i <trace> -d <matching.symbols>`. Verify the manifest
against the actual build before diagnosis. Do not commit extracted symbols.


## Prerequisites

1. **GitHub Repository** with Actions enabled.
2. **Firebase Project** (Auth, Firestore, Crashlytics; its service account is also used for the Google Play upload).
3. **Google Play Console Account** with Service Account access for Alpha track distribution.
4. **Apple Developer Program Membership** with App Store Connect API Key and Distribution Certificate (`.p12`).
5. **Melos 8.10.0** installed locally (`dart pub global activate melos ^8.10.0`).
6. **Submodules**: This project uses submodules (e.g., `shared/cc_core_sdk`). Ensure they are initialized (`git submodule update --init --recursive`).

---

## Required GitHub Secrets

Configure these secrets in `Settings > Secrets and variables > Actions`:

### 1. Android Signing & Firebase / Google Play

| Secret Name                    | Description                                   | How to Get / Format                                    |
|:-------------------------------|:----------------------------------------------|:-------------------------------------------------------|
| `KEYSTORE_BASE64`              | Base64-encoded `.jks` file                    | `[Convert]::ToBase64String([IO.File]::ReadAllBytes("release.jks")) \| Set-Clipboard` |
| `KEYSTORE_PASSWORD`            | Password for the keystore                     | Choose a strong, unique password (never commit it)     |
| `KEY_PASSWORD`                 | Password for the key                          | Choose a strong, unique password (never commit it)    |
| `KEY_ALIAS`                    | Alias of the key in keystore                  | e.g., `release`                                        |
| `FIREBASE_SERVICE_CREDENTIALS` | Full Service Account JSON string for GCP      | Firebase Console > Service Accounts > Generate Key     |
| `FIREBASE_PROJECT_ID`          | Project ID (e.g., `sosachxin`)                | Firebase Console > Project Settings                   |
| `GOOGLE_API_KEY_ANDROID`       | Google API Key for Android services           | Google Cloud Console / Firebase                       |
| `GOOGLE_API_KEY_IOS`           | Google API Key for iOS services               | Google Cloud Console / Firebase                       |

> [!NOTE]
> `FIREBASE_SERVICE_CREDENTIALS` is also used by Fastlane `upload_to_play_store` to upload AABs to Google Play Console (Alpha track). Ensure the Service Account email is invited to Google Play Console under **Users and permissions** with **Release to testing tracks** permissions.

### 2. iOS & TestFlight (App Store Connect & Signing Certificate)

| Secret Name                     | Description                                    | How to Get / Format                                    |
|:--------------------------------|:-----------------------------------------------|:-------------------------------------------------------|
| `APP_STORE_CONNECT_KEY_ID`      | 10-char Key ID                                 | App Store Connect > Users > Keys                       |
| `APP_STORE_CONNECT_ISSUER_ID`   | Issuer ID UUID                                 | App Store Connect > Users > Keys                       |
| `APP_STORE_CONNECT_KEY_CONTENT` | Raw or Base64 encoded `.p8` key                | Original `.p8` key content                             |
| `APPLE_CERTIFICATE_BASE64`      | Base64-encoded `.p12` Distribution Certificate | Export `.p12` from Mac Keychain > Convert to Base64    |
| `APPLE_CERTIFICATE_PASSWORD`    | Password for the `.p12` certificate            | Password set during `.p12` export from Mac Keychain   |

### 3. App env values (generated into `env/prod.json` at build time)

GitHub is the single source of truth for app settings. `.github/actions/flutter-setup` writes `env/prod.json`
from every key listed in `env/prod.example.json`, taking the value from a **Secret** (the three below) or else a
**Repository Variable** of the same name (Settings > Secrets and variables > Actions > *Variables*), e.g.
`APP_NAME`, `API_URL`, `ENABLE_LOGGER`, `ENABLE_VIP_MODE`. A key with no value is left out, so the default in
`PrjEnv` (`modules/app_config/lib/core/config/app/prj_env.dart`) applies. Builds pass the file with
`--dart-define-from-file=env/prod.json`; the step log lists each key and where its value came from, never the
value. To add a setting: add the key to `env/prod.example.json`, read it in `PrjEnv`, and set it in GitHub.

| Secret / Variable Name         | Description                                              | Format                                  |
|:-------------------------------|:---------------------------------------------------------|:----------------------------------------|
| `GEMINI_MODEL_NAME`            | Gemini model used by AI features                         | e.g. `gemini-3.8-flash`                 |
| `IS_FORCE_UPDATE`              | **Default** for the forced app update switch             | `true` / `false` (anything else = off)  |
| `MINIMUM_OS_VERSION_HAS_FORCE` | **Default** minimum app version                          | semver, e.g. `1.2.0`                    |

#### Slack delivery

Slack webhook credentials are server-only Secret Manager values in Firebase
project `sosachxin`. Do not create GitHub Actions secrets or variables for
`SLACK_CRASH_WEBHOOK_URL` or `SLACK_FEEDBACK_WEBHOOK_URL`; the app calls
`relaySlack` in `asia-southeast1` through the Firebase callable SDK instead.
The build env template contains no Slack webhook inputs. See
[Slack relay migration](SLACK_RELAY_MIGRATION.md) for acceptance and rollout limits.

#### Forced app update (Firebase Remote Config)

The live switch is **Firebase Remote Config** (Firebase Console > Run > Remote Config), because env values
are baked into each build and could never reach builds already installed on users' phones:

| Remote Config key          | Type    | Example | Meaning                                              |
|:---------------------------|:--------|:--------|:-----------------------------------------------------|
| `isForce`                  | Boolean | `true`  | Turns the forced update on                           |
| `minimumOsVersionHasForce` | String  | `1.2.0` | Installed app versions (versionName) below it are blocked |

Rule: the app is blocked when `isForce == true` **and** installed version < `minimumOsVersionHasForce`
(semver, numeric per segment: `1.10.0` > `1.9.0`; the build number is ignored). Blocked users see a
full-screen "Update required" page that only opens Google Play / the App Store (feature:
`shared/cc_micro_features/lib/features/app_update/`, config wiring:
`lib/data/repositories/app_update_config_repository_impl.dart`).

- The app fetches once per launch, at most hourly in release builds; publishing a change reaches users on
  their next launch after that interval.
- The two secrets above are only the in-app defaults, used before the first successful fetch, offline, or when
  a key is missing in Remote Config. Leave them unset (= off) unless a build must ship with the gate pre-armed.
- Release order: publish the new version to the stores first, then raise `minimumOsVersionHasForce` and set
  `isForce` to `true`. Use Remote Config conditions (platform) if Android and iOS go live on different days.

---

## Setup Steps

### 1. Workspace Management (Melos)

This project is a monorepo managed with **Melos 8.10.0**. Workspace scripts are defined in the root `pubspec.yaml` under `melos.scripts`.
Locally, run:

```bash
flutter pub get
melos bootstrap
```

### 2. Android Keystore & Credentials

Generate or convert your release keystore to Base64 for GitHub Secrets:

```powershell
# Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("android/app/release.jks")) | Set-Clipboard
```

Paste the clipboard output into the `KEYSTORE_BASE64` secret.

### 3. iOS Certificates & Provisioning

1. Go to [App Store Connect > Users and Access > Integrations](https://appstoreconnect.apple.com/access/api).
2. Generate an **App Store Connect API Key** (Admin or App Manager access) and paste its content into `APP_STORE_CONNECT_KEY_CONTENT`.
3. Open **Keychain Access** on Mac > Certificates > Export `Apple Distribution: Huy Tran Duc` as `dist_cert.p12`.
4. Convert `dist_cert.p12` to Base64:
   ```bash
   # macOS Terminal
   base64 -i dist_cert.p12 | pbcopy
   ```
   Or in PowerShell on Windows:
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("dist_cert.p12")) | Set-Clipboard
   ```
5. Paste the result into `APPLE_CERTIFICATE_BASE64` and set `APPLE_CERTIFICATE_PASSWORD`.

---

## Workflow Structure & Automation

The pipeline is defined in `.github/workflows/firebase-app-distribution.yml`.

### Triggers and safety

- Runs on push / pull request to `qltc`, or manually (`workflow_dispatch`). Changes that only touch `*.md` or
  `docs/**` are ignored.
- **A push to `qltc` is a release**: both distribute jobs run automatically after the quality gate. The distribute
  jobs use `environment: production`; in GitHub go to **Settings > Environments > production** and add *Required
  reviewers* so every release needs a manual approval.
- `concurrency` allows one pipeline per ref (PR runs are cancelled by newer pushes, release runs queue). Jobs have
  timeouts and the token is `contents: read`.
- The workflow runs `melos run gen` once and sets `SKIP_GEN=true`, so the Fastlane lanes do not repeat it. Running a
  lane locally (without `SKIP_GEN`) still generates code first.

### Shipping a TestFlight build on demand

**Actions > CI/CD Pipeline > Run workflow** (branch `qltc`) takes three inputs:

| Input | Values | Effect |
|---|---|---|
| `flavor` | `prod` | App flavor. |
| `platforms` | `all` (default), `ios`, `android` | `ios` builds only the TestFlight upload (no Play alpha release); `android` only the Play one. A push always ships both. |
| `testflight_notes` | free text, optional | Set as the build's **What to Test** in TestFlight. Apple only accepts notes once the build is processed, so with notes the iOS job waits for processing (about 5–20 extra minutes); without notes it uploads and finishes. |

Internal testers receive the build as soon as Apple finishes processing it (App Store Connect > TestFlight >
Internal Testing, with automatic distribution on). The job log ends with `Build <n> uploaded to TestFlight`; that
number is the build to look for in the TestFlight app.

### Jobs & Auto-versioning:

1. **Quality Check**: Runs `melos run gen`, `melos run analyze` and `melos run test`.
   Must pass clean before deployments start.
2. **Android Distribute** (fails if `FIREBASE_SERVICE_CREDENTIALS` is missing; it no longer skips the Play upload silently):
   - Auto-calculates build number: `25 + github.run_number` (at least 26).
   - Builds Release AAB and uploads directly to **Google Play Console (Alpha track)** via `upload_to_play_store`.
3. **iOS Distribute**:
   - Queries App Store Connect for the latest TestFlight build number and auto-increments (`latest + 1`). If the query fails the lane stops immediately instead of guessing a number.
   - Imports `.p12` certificate into a temporary Keychain (`build.keychain`).
   - Downloads the App Store Provisioning Profile (`get_provisioning_profile`). Do **not** pass `cert_id` with the local keychain SHA-1: that parameter is the App Store Connect certificate ID, and a SHA-1 matches nothing ("No certificates for filter").
   - Archives and exports IPA (Gym) with `signingStyle: "manual"` and `teamID: "46KM345YTJ"`.
   - Uploads IPA directly to **TestFlight** (Pilot).

---

> **Firebase App Distribution was removed.** Android builds are delivered only through Google Play (alpha / closed
> testing). The `FIREBASE_APP_ID` secret is no longer used and can be deleted. Testers who are not on the Play
> testing list no longer receive builds.

## Troubleshooting

### Android Build & Memory

- **Java Heap Space Error**: `org.gradle.jvmargs=-Xmx4096m` and `kotlin.daemon.jvmargs=-Xmx2048m` are configured in `android/gradle.properties`. In CI, `GRADLE_OPTS` is passed automatically.
- **`25.0.2` Local JDK Error**: `android/gradle/gradle-daemon-jvm.properties` pins the Gradle daemon to Java 21, so Android Studio should use the JDK 21 toolchain automatically. If Android Studio still reports `java.lang.IllegalArgumentException: 25.0.2`, set **Gradle JDK** to **JDK 21** (`corretto-21`) and restart the Gradle daemon.

### iOS TestFlight & Signing

- **`pod install` fails with "could not read Username for 'https://github.com'"** (often on `BoringSSL-GRPC`): a
  transient failure of an anonymous `git clone` from GitHub, not a credentials problem in this project. The lane
  retries `pod install` up to 3 times and the workflow caches CocoaPods downloads. If it still fails, re-run the job.

- **Single build**: the lane runs `flutter build ios --config-only` (no compile) and lets `gym` do the only real
  build. If an archive ever fails with missing Flutter settings, check that `ios/Flutter/Generated.xcconfig` was
  written by that step.

- **"Could not find a matching code signing identity for type 'AppStore'"** / **"No certificates for filter"**: caused by
  passing a local SHA-1 as `cert_id`. The Fastfile now lets `sigh` match profiles against the certificate imported
  into `build.keychain`. If it still fails, the `.p12` certificate is probably not registered (or was revoked) in the
  Apple Developer team — export a fresh Apple Distribution certificate and update `APPLE_CERTIFICATE_BASE64`.
- **Build/upload succeeds but a capability (e.g. Sign in with Apple) does not work in the release build**: the
  provisioning profile was generated before the capability was enabled on the App ID. A GitHub runner is a fresh
  VM (and the lane wipes `~/Library/MobileDevice/Provisioning Profiles`), so the stale copy lives on Apple's side,
  not in a CI cache. The `beta` lane now guards against it:
  1. After `get_provisioning_profile` it compares every key in `ios/Runner/RunnerRelease.entitlements` with the
     profile's `Entitlements`. If any is missing it regenerates the profile (`force: true`) from the App ID's
     current capabilities, and fails with a clear message if the App ID still does not grant it.
  2. After `gym` it reads the signed IPA (`codesign -d --entitlements`) and aborts **before** the TestFlight upload
     if a required entitlement is absent.
  If both checks pass but the feature still fails at runtime, the cause is not signing: check the iOS API key in
  `GOOGLE_API_KEY_IOS` (must be the key from the real `GoogleService-Info.plist`, with Identity Toolkit allowed for
  the bundle id) and the `[AppleSignInTrace]` logs.
- Use a strong `APPLE_CERTIFICATE_PASSWORD`; do not reuse the bundle id or other guessable text.

- **Duplicate Build Version Error**: Solved automatically by `latest_testflight_build_number` in `Fastfile` which auto-increments the build version past any previously uploaded version on TestFlight.
- **Export Compliance**: `<key>ITSAppUsesNonExemptEncryption</key><false/>` is set in `ios/Runner/Info.plist` to automatically bypass export compliance prompts on App Store Connect.

### Local Command Testing

```bash
# Android - Google Play Console Alpha Track
cd android && bundle exec fastlane build_release flavor:prod

# iOS - TestFlight
cd ios && bundle exec fastlane beta flavor:prod
```

Mobile distribution excludes Slack incoming webhook credentials. Crashlytics remains available. Direct Slack feedback and crash posts are available only in a locally configured debug build. Enable production Slack delivery through a server-owned integration. Rotate any webhooks distributed in earlier builds.
