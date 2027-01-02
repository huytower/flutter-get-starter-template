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

### Java and Node setup action runtimes

The workflow and `flutter-setup` composite use the same SHA-pinned
`actions/setup-java` v5.7.0 (`b6effb05e454b25005698d916606bdc6ffcbf961`).
Backend setup uses `actions/setup-node` v5.0.0
(`a0853c24544627f65ddf259abe73b1d18a591444`). Both declare `runs.using: node24`;
these updates address the Node 20 runtime and setup-java v4 deprecation warnings
seen in run #218. They require a compatible Actions runner (v2.327.1 or newer).
The existing Node 24 force flag remains for other pinned actions; it does not
replace upgrading their declared runtimes.

This changes the setup actions' internal runtime, not the project's toolchains:
Java remains Temurin 21, and backend Node remains 22.24.0 with the existing npm
cache lockfiles. Production release conditions, signing, encrypted symbol
archives and R8 settings are preserved. GitHub-hosted iOS runner allocation
failures are separate from action-runtime deprecation warnings.

The CI/CD pipeline automatically:

- **Validates**: runs, in order code generation
  (`melos run gen`), linting (`melos run analyze`) and unit tests (`melos run test`) across all workspace packages
  using **Melos 8.10.0**, including root app analysis/tests so release-configuration
  and symbol-archive checks run in CI.
- **Android**:
  - Builds Release AAB and uploads directly to **Google Play Console (Alpha / Closed Testing track)** via Fastlane `upload_to_play_store`.
  - Reads version name and build number from `pubspec.yaml` through the shared `tool/release_version.dart`.
    Uses the exact same release identity as iOS (see `docs/tech/development/BUILD.md`).
- **iOS**:
  - Uses the same manifest version and build number as Android, without a separate TestFlight increment.
  - Auto-imports the `.p12` Distribution Certificate and downloads the App Store Provisioning Profile.
  - Builds Release IPA (Gym) with **manual** signing using the freshly downloaded App Store profile (`signingStyle: "manual"`, `teamID: "46KM345YTJ"`) and uploads directly to **TestFlight** (Pilot).

## P2 compile/signing and symbol custody

### Android DEX optimization (Play build 240 follow-up)

Play reported 23% for optimization, shrinking and obfuscation on build 240 (2.1.0).
Release already enables `isMinifyEnabled`, `isShrinkResources` and
`proguard-android-optimize.txt`. Removed app-level blanket keeps for Firebase,
Google Play Services, ML Kit Text Recognition and Flutter plugin implementations:
these prevent R8 from transforming whole libraries. SDK consumer rules handle
their reflective entry points. Flutter engine/JNI keeps, GeneratedPluginRegistrant
and Crashlytics annotation/line-number attributes remain. Do not restore blanket
SDK keeps to address one missing class; investigate the dependency or precise
reflective entry point instead.

Flutter's `--obfuscate` affects Dart symbols, not Android DEX; it does not replace
R8. The Play percentages are optimization coverage, not the reduction in AAB size.
See [Android DEX optimization guidance](https://developer.android.com/google/play/vitals/code-optimization)
and [keep-rule effects](https://developer.android.com/topic/performance/app-optimization/keep-rules-overview).

Local validation on 1 January 2027: an explicitly authorized, signed prod-release
AAB build completed in 449.5 seconds with no R8 errors; nothing was uploaded to
Google Play. Build number 241 was overridden for this check without changing
`pubspec.yaml`. The command used the lane's production target, obfuscation and
icon flags, with a separate Dart-symbol directory:

```text
BUILD_NUMBER=241 flutter build appbundle --target lib/main.dart --release --flavor prod --dart-define-from-file=env/prod.json --build-number=241 --no-tree-shake-icons --obfuscate --split-debug-info=build/symbols/android-r8-241
```

This historical check used the retired Android environment override. Current releases use the shared
`pubspec.yaml` version on both platforms; `BUILD_NUMBER` no longer overrides Android Gradle configuration.

- Artifact: `build/app/outputs/bundle/prodRelease/app-prod-release.aab`, reported
  78.2 MB; packaged manifest is `vn.sosachxin.finance`, version `2.1.0`, code `241`.
- SHA-256: `BB0D4FD13BA61F084D5A5B88C0D0C5BC2EA445B13FF6208B0A59CDA512A389FC`.
- R8 9.3.28 produced fresh `configuration.txt`, `configanalyzer.html/.pb`,
  `mapping.txt/.prt`, `seeds.txt`, `usage.txt` and resource reports. No removed
  library-wide keep remains in the resolved configuration. Of 2,987 class
  mapping entries under Firebase/GMS/ML Kit, 2,864 have non-identity mappings;
  this is evidence of R8 processing, not a Play optimization score.
- The AAB contains one DEX totaling 6,564,036 uncompressed bytes, embeds R8 mapping
  metadata, and passes `verify_android_native_libraries.ps1` for all three ABIs.
  `jarsigner -verify` reports `jar verified`, with self-signed/no-timestamp and
  ZIP streaming-order warnings; it does not establish Play acceptance.
- The build emitted dependency deprecation/Java 8 warnings and pre-strip DWARF
  warnings. NDK `llvm-readelf --sections` confirmed the packaged `base/lib/*/libapp.so`
  has no `.debug_info`, `.debug_line`, `.debug_str` or `.debug_abbrev` sections in
  any of the three ABIs. Native `.sym` files are present in bundle metadata and
  separate Dart symbols exist for arm, arm64 and x64.

These reports supersede the old October 2026 outputs. Device behavior and Google's
final DEX metrics are still unverified. Before the next upload:

1. Use the existing signed prod-release lane; retain its matching R8 mapping and
   Dart symbols. Inspect the new `configuration.txt`, `seeds.txt`, `usage.txt` and
   `mapping.txt` for unexpected library-wide retention or missing entry points.
2. Test the optimized release on a device: cold launch/plugin registration,
   Google/phone sign-in, Firestore sync/account switching, AI image/text entry and
   ML Kit OCR, location, speech, notifications and Crashlytics deobfuscation.
3. Upload that exact AAB and check Play's affected-package detail: all three DEX
   metrics must meet the reported threshold (currently 25%). Do not claim the
   warning cleared from source checks or estimate its new percentage locally.

The user subsequently authorized a local release APK for device testing, without
upload. `flutter build apk` with the same target/flavor/version/R8/obfuscation
flags succeeded in 235.4 seconds. APK-specific Dart symbols are in
`build/symbols/android-r8-apk-241`.

- APK: `build/app/outputs/flutter-apk/app-prod-release.apk`, reported 44.2 MB,
  package `vn.sosachxin.finance`, version `2.1.0 (241)`, target SDK 37.
- SHA-256: `F418ACE19BD66A0456D767EF9383ABBAC6C847B1EC2CF89AE964C01C7302597B`.
- `apksigner verify --verbose` passed with APK Signature Scheme v2 and one signer.
  One DEX contains 6,564,036 uncompressed bytes, matching the AAB DEX size.
- ELF headers for `libflutter.so` and `libapp.so` passed for arm/arm64/x64; the
  packaged `libapp.so` files lack the checked DWARF debug sections after stripping.
  The previously built AAB SHA-256 remained unchanged. No installation, device
  execution or Google Play upload was performed by this APK build.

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

## GitHub environments for each app

Configure app settings in **Settings > Environments**. The app name alone means
the production environment: QLTC uses `qltc`, with `qltc-ci` for checks.
Quality/unsigned PR jobs use `<app>-ci`; store jobs use `<app>`. Backend emulator
checks need no environment. Manual dispatch selects `app`; push/PR on `qltc`
defaults to QLTC. No other app is currently selectable.

`qltc` contains 8 Secrets and 22 Variables. `qltc-ci` contains the same 22
Variables and no environment Secrets. Release access is restricted to branch
`qltc`; the CI environment allows PR merge refs. Deployment reviewers can be
configured independently without blocking public-only CI checks.

### Release Secrets (only in `<app>`)

| Secret | Content |
|---|---|
| `KEYSTORE_BASE64` | Base64 of the original Android keystore |
| `KEYSTORE_PASSWORD` | Keystore password |
| `KEY_PASSWORD` | Android key password |
| `APPLE_CERTIFICATE_BASE64` | Base64 of the distribution `.p12` with its private key |
| `APPLE_CERTIFICATE_PASSWORD` | `.p12` password |
| `APP_STORE_CONNECT_KEY_CONTENT` | Original `.p8` PEM or Base64 content |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Complete service-account JSON used for Play upload |
| `SYMBOLS_ARCHIVE_PASSWORD` | Separate random symbol-archive passphrase, at least 32 characters |

The Play service account must have access to the app and release-to-testing
permission in Play Console. Its JSON is a Secret, even if the service account
was originally created by Firebase.

### Public Variables (in `<app>` and `<app>-ci`)

| Group | Variables |
|---|---|
| Signing/API identifiers | `KEY_ALIAS`, `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APPLE_TEAM_ID` |
| Native/store identifiers | `ANDROID_APPLICATION_ID`, `IOS_BUNDLE_ID`, `APP_STORE_APP_ID` |
| Firebase client configuration | `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_IOS_API_KEY`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID` |
| Apple service identifiers | `APNS_KEY_ID`, `DEVICECHECK_KEY_ID`, `APPLE_AUTH_KEY_ID` |
| App settings | `APP_NAME`, `API_URL`, `ENABLE_DEV_CRASH_LOG_VIEWER`, `ENABLE_VIP_MODE`, `GEMINI_MODEL_NAME`, `IS_FORCE_UPDATE` |

Firebase client API keys identify the app/project and are public by design;
keep them restricted to the appropriate Firebase APIs. A Gemini Developer API
key is a separate private credential and must not be stored as one of these
Variables. Key IDs are public identifiers; the corresponding private keys stay
in Secrets or their existing server-side custody.

`MINIMUM_OS_VERSION_HAS_FORCE` is intentionally unset: GitHub rejects empty
Variable values, and `PrjEnv` already defaults to the required empty string.
Set it as a Variable in both environments only when a nonempty value is needed.

### Migration and adding another app

The new names replace `FIREBASE_SERVICE_CREDENTIALS` with
`GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, and `GOOGLE_API_KEY_ANDROID` /
`GOOGLE_API_KEY_IOS` with `FIREBASE_ANDROID_API_KEY` / `FIREBASE_IOS_API_KEY`.
`FIREBASE_APP_ID` is obsolete; use the explicit Android/iOS App ID Variables.

The existing repository Secrets/Variables and empty legacy `production`
environment remain during migration. The running workflow still needs them
until this workflow change is published. After an approved release verifies the
new configuration, remove the 18 legacy repository Secrets and 4 app-specific
repository Variables; app credentials should then live only in their app's
environment. Do not remove them before the new workflow is active.

For another app, create `<app>` and `<app>-ci`, add its public Variables to both
and its private credentials only to `<app>`, allow its release branch, and add
its name to the dispatch choices. Native targets, bundle/package IDs, OAuth
clients, Firebase templates, store identifiers and Fastlane identities still
need to be configured for that app. Environment selection alone does not
convert the current QLTC native targets into another app.

### App env values (generated into `env/prod.json` at build time)

GitHub is the single source of truth for app settings. `.github/actions/flutter-setup` writes `env/prod.json`
from every key listed in `env/prod.example.json`, using the **Variables** resolved for the job's environment, e.g.
`APP_NAME`, `API_URL`, `ENABLE_LOGGER`, `ENABLE_VIP_MODE`. A key with no value is left out, so the default in
`PrjEnv` (`modules/app_config/lib/core/config/app/prj_env.dart`) applies. Builds pass the file with
`--dart-define-from-file=env/prod.json`; the step log lists each key and where its value came from, never the
value. To add a setting: add the key to `env/prod.example.json`, read it in `PrjEnv`, and set it in GitHub.

| Variable Name                  | Description                                              | Format                                  |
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
- The two update Variables above are only the in-app defaults, used before the first successful fetch, offline, or when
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
  jobs use the `qltc` environment; in GitHub go to **Settings > Environments > qltc** and add *Required
  reviewers* so every release needs a manual approval.
- `concurrency` allows one pipeline per ref (PR runs are cancelled by newer pushes, release runs queue). Jobs have
  timeouts and the token is `contents: read`.
- The workflow runs `melos run gen` once and sets `SKIP_GEN=true`, so the Fastlane lanes do not repeat it. Running a
  lane locally (without `SKIP_GEN`) still generates code first.

### Shipping a TestFlight build on demand

**Actions > CI/CD Pipeline > Run workflow** (branch `qltc`) accepts these inputs:

| Input | Values | Effect |
|---|---|---|
| `app` | `qltc` | Uses `qltc-ci` for checks and `qltc` for store credentials. |
| `release` | `false` (default), `true` | `false` verifies only; `true` enables the selected store uploads. |
| `flavor` | `prod` | App flavor. |
| `platforms` | `all` (default), `ios`, `android` | `ios` builds only the TestFlight upload (no Play alpha release); `android` only the Play one. A push always ships both. |
| `testflight_notes` | free text, optional | Set as the build's **What to Test** in TestFlight. Apple only accepts notes once the build is processed, so with notes the iOS job waits for processing (about 5–20 extra minutes); without notes it uploads and finishes. |

Internal testers receive the build as soon as Apple finishes processing it (App Store Connect > TestFlight >
Internal Testing, with automatic distribution on). The job log ends with `Build <n> uploaded to TestFlight`; that
number is the build to look for in the TestFlight app.

### Jobs & Shared versioning:

1. **Quality Check**: Runs `melos run gen`, `melos run analyze` and `melos run test`.
   Must pass clean before deployments start.
2. **Android Distribute** (fails if `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` is missing; it no longer skips the Play upload silently):
   - Uses the version name and build number committed in `pubspec.yaml`.
   - Builds Release AAB and uploads directly to **Google Play Console (Alpha track)** via `upload_to_play_store`.
3. **iOS Distribute**:
   - Uses the same `pubspec.yaml` release identity as Android. The shared build is explicitly bumped before release, never calculated per platform.
   - Imports `.p12` certificate into a temporary Keychain (`build.keychain`).
   - Downloads the App Store Provisioning Profile (`get_provisioning_profile`). Do **not** pass `cert_id` with the local keychain SHA-1: that parameter is the App Store Connect certificate ID, and a SHA-1 matches nothing ("No certificates for filter").
   - Archives and exports IPA (Gym) with `signingStyle: "manual"` and `teamID: "46KM345YTJ"`.
   - Uploads IPA directly to **TestFlight** (Pilot).

---

> **Firebase App Distribution was removed.** Android builds are delivered only through Google Play (alpha / closed
> testing). The `FIREBASE_APP_ID` secret is no longer used and can be deleted. Testers who are not on the Play
> testing list no longer receive builds.

## Troubleshooting

### Flutter native library startup crashes

Android uses legacy JNI packaging for both direct APKs and Play-generated APKs,
so the installer extracts native libraries instead of loading them directly from
uncompressed APK entries. This mitigates loader compatibility failures; it cannot
repair an installation missing its ABI split. It can increase installed storage.

Before Play upload, Fastlane runs `scripts/verify_android_native_libraries.ps1`.
The PR bundle check runs it too. It rejects missing, empty or non-ELF
`libflutter.so` / `libapp.so` for armeabi-v7a, arm64-v8a and x86_64.
The quality job tests the verifier with valid and defective synthetic bundles.

For `MissingLibraryException: Could not find 'libflutter.so'`, verify the actual
affected release and installation source before attributing the failure to ABI
filters or a rooted device. A successful AAB check alone does not prove that all
device APK splits were installed.

Manual release checks:
- Inspect APKs generated from the new AAB: native libraries should be compressed
  and the merged application manifest should enable native library extraction.
- Install/update through the Play test track on Android 11 ARM64 (including Galaxy
  A70 if available), then cold-launch repeatedly and check Crashlytics.
- Check a 32-bit ARM device and a current Android device as well. Do not distribute
  the base APK alone; use Play or install the complete matching APK set.
- Do not clear user data to validate this packaging change.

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

- **Duplicate Build Version Error**: Check used build numbers on both stores, then raise the shared `+N` in `pubspec.yaml` above both. Neither lane silently increments it. If only one platform failed to upload, retry that platform with the same manifest; an already uploaded platform requires a new shared build for another upload.
- **Export Compliance**: `<key>ITSAppUsesNonExemptEncryption</key><false/>` is set in `ios/Runner/Info.plist` to automatically bypass export compliance prompts on App Store Connect.

### Local Command Testing

```bash
# Android - Google Play Console Alpha Track
cd android && bundle exec fastlane build_release flavor:prod

# iOS - TestFlight
cd ios && bundle exec fastlane beta flavor:prod
```

Mobile distribution excludes Slack incoming webhook credentials. Crashlytics remains available. Direct Slack feedback and crash posts are available only in a locally configured debug build. Enable production Slack delivery through a server-owned integration. Rotate any webhooks distributed in earlier builds.
