---
name: flutter-core-sdk
description: Use when adding, changing, moving, or consuming anything in shared/cc_core_sdk (cc_sdk, cc_sdk_ui, cc_mixin, cc_sdk_data, capability packages) — the Flutter engine meant to be reused across many apps AND many business domains. Covers the cross-domain "second-domain test", ring structure (core / optional capabilities / design system), dependency budget, API stability, known domain leaks to relocate, the submodule commit workflow, and adopting the SDK in a new project.
---

# Flutter Core SDK (`shared/cc_core_sdk`)

The SDK is the **universal engine** shared by every app built from this template — finance today, but also
e-commerce, health, education, or anything else tomorrow. Its value is reuse across **projects and domains**:
a change here is felt by every consumer, so it must stay **project-blind**, **domain-blind** and
**state-management agnostic**. Repo-wide rules live in `AGENTS.md`; this skill covers only the SDK layer.

## Goal and the second-domain test

Before putting anything in the SDK, ask: *"Would an e-commerce, health, or education app use this exactly as is?"*

- **Yes** → SDK.
- **Only after renaming or removing business terms** → generalize it first (parameters, generics, interfaces),
  then put it in the SDK.
- **No** (it knows money, wallets, categories of expense, receipts, budgets, loans, ...) → it belongs in
  `modules/domain_features` or the app shell, built on SDK primitives.

Neutral vocabulary only: no domain nouns in class names, doc comments, enum values, or default text.

## Rings (what may depend on what)

1. **Core (domain-free, always present):** `CcFailure` (open on purpose: apps add failures, so it is not
   `sealed`), `.Log()`, mixins, generic entities (user, device, message), pagination.
2. **Optional capabilities (vendor- or platform-specific):** analytics, crash reporting, uncaught-error handling (`catcher_2`), AI/Gemini, speech, Slack
   feedback, location, phone-number helpers. Each sits behind an interface in the core ring and its vendor
   implementation lives in its own package, so an app that does not use it does not pull its dependencies.
3. **Design system:** tokens (`CcBaseColors`, `CcSpace*`), the scale curve and window classes (`CcScale`,
   `CcWindowSizeClass`), and generic components only (buttons, cards, inputs, dialogs, adaptive layout, state
   views). Domain-shaped or showcase widgets (wallet, expense category, onboarding badge, reward banner) do
   not belong here.

Inner rings never import outer rings. The core ring has no vendor SDK dependency.

## Dependency budget

- Every new `pubspec` dependency in the core ring needs a justification a second domain would also accept.
- Heavy or vendor packages (Firebase, AI, speech, maps) go in the capability ring behind an interface, never
  in the core ring's `pubspec.yaml`.
- Prefer injected abstractions (`Analytics`, `CrashReporter`, `AiClient`) over static calls to a vendor.
- Reference pattern already in the SDK: `CcNetworkInfo` (`cc_sdk`) and `CcMessagingService` (`cc_sdk_data`) are
  abstract interfaces; the Firebase implementation of messaging lives outside the core
  (`cc_micro_features/lib/features/messaging/data/services/`). Canonical capability example: `CcAnalytics`
  (interface + `CcNoopAnalytics` in `cc_sdk`) implemented by `CcFirebaseAnalytics` in the `cc_sdk_firebase` package,
  registered `@LazySingleton(as: CcAnalytics)` and wired through `ExternalModule(CcSdkFirebasePackageModule)`.
  Copy this shape for every new vendor capability.
- Do not add new static-only vendor helpers (private constructor + static methods calling a vendor SDK): they
  cannot be mocked or swapped. All former static vendor helpers are migrated (AI, analytics, crash reporting,
  app attestation, Slack, speech, location, phone); keep it that way.
- Configuration: `CcSdkConfig.configure()` holds only what every package reads without injection (app
  name, the `.Log()` switch; `CcAppTrackName` is its read-only view). Everything else is configured where
  it is used: a capability takes its settings through its constructor from an app-registered interface
  (`CcFirebaseAiConfig`, implemented by the app's `PrjFirebaseAiConfig`), or a vendor helper's
  `configure(...)` (Slack webhook). Product concerns (route paths, upload paths, product flags) never enter
  the SDK. The SDK never reads `.env` files, `dotenv` or `--dart-define` keys itself.
- **`get_it` + `injectable` in the core ring is a deliberate choice, not a leak.** Every app built on this SDK
  uses them as its DI standard, and each SDK package registers its own services through
  `@InjectableInit.microPackage()` so the app wires the SDK with one `ExternalModule(...)` per package. The cost
  is accepted: an app on another DI container cannot use the SDK's registrations as is. Keep the coupling
  limited to annotations on implementation classes and each package's `lib/core/di/`; public interfaces and
  widgets never take or return `GetIt` or call `getIt` themselves (constructor injection, root `AGENTS.md`
  section IV), so the classes stay usable by hand. Do not add another DI or service-locator package.

## Known domain leaks to relocate (audit of the current SDK)

Found by file names, keyword search and `pubspec` review; confirm coupling depth before moving. A move is a
structural change: present a plan and get the user's confirmation first (`AGENTS.md` rule 20).

| Where | Why it leaks | Direction |
|---|---|---|
| `cc_sdk/.../cc_receipt_scan_helper.dart` | receipt scanning is a finance use case | **Done (2.0.0):** removed; the app owns `ReceiptImagePickerHelper` |
| `cc_sdk_ui/lib/widgets/wallet/cc_wallet_item.dart` | wallet widget | **Done (2.0.0):** removed; the app owns `PrjWalletItem` |
| `cc_sdk_ui/lib/widgets/category/*` | expense-category shaped | **Done (2.0.0):** removed; the app owns `PrjCategory*` |
| `cc_gemini_helper`, `cc_slack_*`, `cc_speech_helper` | tied to one vendor | **Done (2.0.0):** `CcAiClient`, `CcFeedbackReporter`, `CcSpeechRecognizer` + capability packages |
| `cc_sdk/pubspec.yaml` (was 27 dependencies) | every consumer inherited every vendor SDK | **Done (2.0.0):** 15 left, no vendor service SDK. **Unreleased:** 12 left. Still in core: `connectivity_plus`, `internet_connection_checker_plus`, `device_info_plus`, `package_info_plus`, `path_provider`, `shared_preferences` (platform plugins for universal concerns), `dartx` (re-exported as public API) |
| `catcher_2` in `cc_sdk` | a third-party error-handling library in the core ring | **Done (Unreleased):** moved to the `cc_sdk_catcher` capability package |
| vendored gson (`ccGson`, 922 lines + `ansicolor`) | a non-standard serializer, only used by `.Log()` | **Done (Unreleased):** removed; `.Log()` uses `dart:convert`, models use `json_serializable` |
| `cc_mixin` → `cc_sdk_ui` | a behavior package pulled the whole design system | **Done (Unreleased):** widget-building mixins moved to `cc_sdk_ui`; `cc_mixin` depends on `cc_sdk_data` only |
| `loadmore`, `curved_navigation_bar_pro` | small, rarely maintained widget packages in the design system | **Done (Unreleased):** replaced by `CcLoadMoreList`; the bar is adapted into `cc_sdk_ui` (MIT notice kept) |
| `CcFeatureFlags.isVipModeEnabled` (`ENABLE_VIP_MODE`) | product concept in a core config type | **Done (2.0.0):** removed; the app reads it via `PrjFeatureFlags` |
| `CcUserEntity.linkedProviderIds` doc | described the field in Firebase terms | **Done:** described provider-neutrally |
| `cc_micro_features`: `FirebaseAuthRepository` (in `domain/`) | the abstraction is named after its vendor | **Done:** renamed `AuthRepository` (exported from `export_auth.dart`); `FirebaseAuthRepositoryImpl` stays in `data/` |
| `CcSdkConfig` (12 fields), `CcFeatureFlags`, `CcRouteConfig`, `CcCrashLogEnv` | one global config for every capability and product concern (Dio logging, pinning, routes, crash-log path, AI model) | **Done (Unreleased):** `CcSdkConfig` keeps `appName` + `enableLogger`; AI model via `CcFirebaseAiConfig` (DI); the rest moved to the app |
| `cc_sdk_ui` → `cc_sdk` (and re-export of `export_cc_sdk.dart`) | a design system pulled device/network/storage plugins and the whole core API | **Done (Unreleased):** `CcScale` / `CcWindowSizeClass` moved into `cc_sdk_ui`; no dependency, no re-export |
| `CcRewardCompletionBanner`, `CcGuidelineBadge` | a showcase banner and the app's onboarding badge in the design system | **Done (Unreleased):** moved to the app (`RewardCompletionBanner`, `GuidelineBadgeView`) |
| `flutter_udid` in `cc_sdk` (+ a `CcDeviceEntity` pre-resolved at boot) | a long-lived hardware id is a per-app privacy decision; the boot lookup was unused | **Done (Unreleased):** `CcDeviceIdProvider` in core, `CcUdidDeviceIdProvider` in `cc_sdk_device`; no boot pre-resolve |
| `buildDomainGradientAppBar` in `cc_sdk_ui` | a domain word in an SDK name, and a top-level function | **Done (Unreleased):** `CcGradientAppBar.create` |
| `BiometricFailure`, `CurlFailure` in `cc_sdk_data`; `flutter` runtime dependency | feature / tool-named failures in the core; a pure-Dart package depending on Flutter | **Done (Unreleased):** removed; `cc_sdk_data` is pure Dart at runtime |

## Stability and versioning

- The public API is what the barrel files export. Prefer additive changes; when a symbol is wrong or no longer
  needed, **remove or rename it directly**.
- **No deprecation, ever.** Do not add `@Deprecated` annotations or transition releases, whether one app or many
  use the SDK. Inside this workspace, update every caller in the same change.
- **Tags, not deprecation, protect other apps.** A release with any breaking change bumps the major version
  (`2.x` → `3.0.0`) and is tagged `vX.Y.Z`. Each app pins a tag and moves to the next major on its own
  schedule, following the CHANGELOG migration lines; nothing forces an app to upgrade the day a breaking tag
  ships. Additive changes are minor releases, fixes are patch releases.
- Every removal or rename is a breaking change: list it under `### Breaking` in the package `CHANGELOG.md` with
  a one-line migration step (what to use instead).
- One version for the whole SDK: all packages under `shared/cc_core_sdk` carry the same `version:` in
  `pubspec.yaml` (currently `2.0.0`; the breaking changes under `## Unreleased` make the next one `3.0.0`) and
  are bumped together.
- Every package keeps a `CHANGELOG.md`; changes go under `## Unreleased` until the next release.
- Keep a minimal example app (or the test suite) that uses the SDK with **no** domain features, as proof the
  SDK stands alone. A change that breaks it is a domain leak or a hidden dependency.

## Package map

| Package | Owns | Entry point |
|---|---|---|
| `cc_sdk` | Network/device helpers, DI core, `CcSdkConfig` (app name, logger switch), capability interfaces, crash-reporter interface and log file path, the `.Log()` extension | `export_cc_sdk.dart` |
| `cc_sdk_ui` | Design system and widget catalog (adaptive layout, buttons, cards, dialogs, inputs, text, shimmer, navigation incl. `CcAdaptiveNavigationScaffold`, `CcLoadMoreList`), tokens (`CcBaseColors`, `CcSpace*`), `CcScale`, `CcWindowSizeClass`, `CcContextExtension`, `CcMaxWidth`, `CcTwoColumn`, widget-building mixins (view config, pull-to-refresh, load-more). Does not depend on `cc_sdk`: import both barrels when you need both | `export_cc_sdk_ui.dart` |
| `cc_mixin` | Behavior-only mixins: pagination, back-button | `export_cc_mixin.dart` |
| `cc_sdk_data` | Core entities/models, `CcFailure` hierarchy, shared domain services | `export_cc_sdk_data.dart` |
| `cc_sdk_firebase` | Capability ring: Firebase implementations of core interfaces (`CcFirebaseAiClient`, `CcFirebaseAnalytics`, `CcFirebaseCrashReporter`, `CcFirebaseAppAttestation`). Only package allowed to import Firebase SDKs (migration in progress) | `export_cc_sdk_firebase.dart` |
| `cc_sdk_catcher` | Capability ring: uncaught-error handling on `catcher_2` (`CcCatcherBootstrap`, `CcCrashReporterHandler` forwarding to `CcCrashReporter`); no DI | `export_cc_sdk_catcher.dart` |
| `cc_sdk_slack` | Capability ring: Slack webhook implementations (`CcSlackHandler` crash alerts, `CcSlackFeedbackReporter` as `CcFeedbackReporter`); captions come translated from the app | `export_cc_sdk_slack.dart` |
| `cc_sdk_device` | Capability ring: device-plugin implementations (`CcDeviceLocationService` as `CcLocationService`, `CcSpeechToTextRecognizer` as `CcSpeechRecognizer`, `CcUdidDeviceIdProvider` as `CcDeviceIdProvider`) | `export_cc_sdk_device.dart` |
| `cc_sdk_phone` | Capability ring: `CcLibPhoneNumberValidator` (`phone_numbers_parser`) as `CcPhoneNumberValidator`; `cc_sdk` ships the dependency-free `CcBasicPhoneNumberValidator` | `export_cc_sdk_phone.dart` |

Dependency direction (verified from `pubspec.yaml` and imports): `cc_sdk` → `cc_sdk_data` (pure Dart);
`cc_sdk_ui` → Flutter only (no SDK package); `cc_mixin` → `cc_sdk_data`; capability packages (`cc_sdk_firebase`, `cc_sdk_catcher`, `cc_sdk_slack`,
`cc_sdk_device`, `cc_sdk_phone`) → `cc_sdk`. Never the reverse, never a cycle. A mixin that builds widgets goes in
`cc_sdk_ui/lib/src/mixins/`; `cc_mixin` stays free of the design system (presentation goes through an overridable
hook, e.g. `CcDoubleBackToExitMixin.showBackPressHint`).

Third-party widget code: prefer writing it in the SDK over adding a small, rarely maintained widget package. When
adapting an existing package's code, keep its license notice on each file and a `LICENSE` in the folder
(`cc_sdk_ui/lib/src/widgets/navigation/curved/` is the reference).

Encapsulation: every SDK package keeps its implementation in `lib/src/`; the only public entry points are the
`export_*.dart` barrel and, by the DI convention, `lib/core/di/` (`di.dart` / `di.module.dart`). Consumers and
sibling SDK packages import barrels only (no `package:x/src/...`). New files go under `lib/src/`, and only what
consumers need is exported from the barrel.

## Hard rules (a violation breaks reuse)

1. **Project- and domain-blind.** No import of `lib/` (App Shell), `modules/*`, `cc_micro_features`, `domain_features`, or any
   app name, brand, URL, key, or business term. If a widget needs app text/colors/behavior, take it as a
   parameter or an abstract interface the app implements.
2. **No reactive state management.** No `bloc`, `flutter_bloc`, `get` (`GetxController`, `Obx`, `.obs`,
   `Get.context`). No SDK package depends on `get`; helpers take a `BuildContext` or use `Navigator` /
   `FocusManager`.
3. **No i18n coupling.** The `message` module is app-specific. SDK widgets receive already-translated `String`s.
4. **Colors/typography.** Use `CcBaseColors` and `context.ccColorScheme` / `context.ccTextTheme`. No `Colors.*`,
   hex, or hardcoded font size/weight/family.
5. **Scale and layout.** Sizes via `context.respDim/respPadding/respIconSize/respFontSize` (single `CcScale` curve,
   never a private `width / 360`). Layout branches on `CcWindowSizeClass` measured from the space given
   (`CcAdaptiveBuilder`, `LayoutBuilder`), never on `Platform` or device type.
6. **Results and errors.** UseCases/repositories return `Result<T, CcFailure>` (`multiple_result`); add a new
   failure as a subclass of `CcFailure` in `cc_sdk_data/lib/src/domain/failures/`.
7. **Logging.** `.Log()` only; never `print()` or `developer.log()` directly.
8. **DI.** Services are `@lazySingleton`, never eager `@singleton` (the SDK is on the boot path, target < 2 s).
   One `lib/core/di/di.dart` per package; annotate classes in place. Collaborators come in through the
   constructor; `getIt` is used only in the package's `di.dart` (root `AGENTS.md` section IV).
9. **Naming and files.** Suffix-first `lower_snake_case`, `Cc` class prefix, ~200–300 lines per file, `const`
   wherever possible, export through the package's `export_*.dart` barrel only. File = type, no
   abbreviations (`Btn`, `Bg`), boolean `has` prefix: root `AGENTS.md` rule 12.

## Reuse-first workflow

Before writing any widget, helper, extension, or mixin:

1. Search the SDK with CodeGraph (`codegraph_explore "<what you need>"`); fall back to `rg` under
   `shared/cc_core_sdk` only for non-indexed files.
2. If something close exists, **extend it** (new parameter, named constructor, variant) rather than adding a
   parallel one.
3. Decide where new code belongs:
   - Generic, no app knowledge, useful to a second project → **SDK** (this skill applies).
   - Knows about this app's entities, copy, colors (`PrjColors`), or flows → `modules/domain_features` or the app
     shell, built on top of SDK pieces.
   - Reusable vertical with its own data/domain/presentation (auth, biometric, ...) → `shared/cc_micro_features`.
4. Check blast radius before editing an existing SDK symbol: `codegraph_explore "<SymbolName>"` lists callers
   across the app. Prefer additive, backward-compatible changes; a breaking change needs a plan and the user's OK.

## Adding to the SDK: checklist

- [ ] Passes the second-domain test, ring placement and dependency budget above.
- [ ] Passes the Hard rules above: barrels, vendor-free core, no app imports,
      no reactive state), and grep the new files for `Colors.` and `print(`.
- [ ] Exported from the correct `export_*.dart` barrel; no consumer imports a deep file path.
- [ ] Public API documented with a `///` doc comment and a one-line usage example.
- [ ] Widgets: verified compact → large, portrait and landscape, no overflow, touch targets adequate.
- [ ] Tests added under the package's `test/` (see `cc_sdk_ui/test/widgets/adaptive/` for the pattern).
- [ ] `flutter analyze` clean in the package; `dart run build_runner build --delete-conflicting-outputs` run if DI
      or generated code changed.
- [ ] If the SDK's public surface changed, update the package `README.md` / `AGENTS.md`.

## Submodule workflow (important)

`shared/cc_core_sdk` is a **git submodule** (`huytower/cc_core_sdk`). Editing files here does not commit them to
the parent repo.

1. Work only on `main`, or on a short-lived branch that is merged into `main` by a PR on
   `huytower/cc_core_sdk`. Never detach the submodule or check out another commit/branch unless the user asks
   (root `AGENTS.md`, "Submodule branch rule"); report a pointer mismatch instead of fixing it.
   Commit and push **inside** `shared/cc_core_sdk`.
2. Then, in the parent repo, commit the updated submodule pointer as a separate change.
3. Never push without the user's explicit go-ahead.
4. Stray local noise (e.g. `.dart_tool/` files showing as modified) is not part of an SDK change; do not commit it.

## Distribution

- **Today (one consumer app):** submodule + `path:` dependencies. This keeps SDK and app changes in one
  workspace, which is the fastest loop while this template is the only consumer.
- **Planned, once a second app uses the SDK:** consumers depend on a released tag instead of a submodule, one
  entry per package they need:
  ```yaml
  dependencies:
    cc_sdk:
      git:
        url: https://github.com/huytower/cc_core_sdk
        path: cc_sdk
        ref: v3.0.0
  ```
  At that point: tag every release `vX.Y.Z` (all packages share the version), and each app bumps its `ref:` on
  purpose. A breaking change still ships with no deprecation (see **Stability and versioning**): it is a new
  major tag, and an app on the previous tag keeps working until it chooses to move, using the CHANGELOG
  migration lines. Use a local `pubspec_overrides.yaml` with `path:` only while developing an SDK change against
  an app. Moving this template off the submodule is a structural change: present a plan and get the user's
  confirmation first (root `AGENTS.md` rule 20).

## Adopting the SDK in a new project

1. Today: add the submodule (`git submodule add <cc_core_sdk url> shared/cc_core_sdk`). Once the SDK is
   distributed by tag (see **Distribution**), depend on the tag with `git:` + `ref:` instead.
2. With the submodule, reference the packages by `path:` in the workspace/app `pubspec.yaml`, add them to
   `melos.yaml` packages, run `melos bootstrap`.
3. Call the SDK's DI entry (`initMicroPackage()`) from the app's `@InjectableInit` via
   `externalPackageModulesBefore`; follow the boot order in `AGENTS.md` (env first, then parallel init).
4. Provide the app-owned pieces the SDK deliberately does not: theme (`PrjColors` built on `CcBaseColors`),
   translations, repository implementations, feature flags values.
5. Import only through the barrels: `package:cc_sdk/export_cc_sdk.dart`,
   `package:cc_sdk_ui/export_cc_sdk_ui.dart`, `package:cc_mixin/export_cc_mixin.dart`,
   `package:cc_sdk_data/export_cc_sdk_data.dart`.
6. Multi-screen support (phones, foldables, 7"/10" tablets, iPad, landscape) — the SDK widgets adapt by
   themselves; the app adds:
   - **Orientation:** call `CcOrientationPolicy.apply(MediaQuery.sizeOf(...))` once before `runApp`, and wrap
     the app in `CcOrientationPolicyScope` (in `MaterialApp.builder`) so it re-applies on every window change
     (phones portrait, tablets free).
   - **iOS `Info.plist`:** `UISupportedInterfaceOrientations` = portrait (iPhone);
     `UISupportedInterfaceOrientations~ipad` = all four; do **not** set `UIRequiresFullScreen`, so iPad Split
     View / Slide Over work (the layouts follow the window width).
   - **Android `AndroidManifest.xml`:** no `android:screenOrientation` on the activity (a manifest lock also
     locks tablets, and Android 16+ ignores it on screens >= 600 dp); keep `configChanges` including
     `orientation|screenSize|smallestScreenSize|screenLayout` so resizing does not restart the activity.
   - **Navigation shell:** `CcAdaptiveNavigationScaffold` (bottom bar below the expanded window class, rail
     from it, page state kept across the switch); the app passes its tabs, colours and badges (this
     template: `lib/presentation/main_navigation/navigation_bar.dart`).
   - **Tests:** lay each screen out on `CcReferenceWindows.all`.

## Quick reference

- Logging: `value.Log('tag')` (maps and lists as JSON). No serializer in the SDK: models use `json_serializable`.
- Uncaught errors: `CcCatcherBootstrap` (`cc_sdk_catcher`) → `CcCrashReporter`; caught ones: `recordError`.
- Paged lists: `CcPaginationMixin` (`cc_mixin`) + `CcLoadMoreList` / `CcLoadMoreMixin` (`cc_sdk_ui`).
- Spacing tokens: `CcSpaceXS/SM/MD/LG/XL` (4/8/12/16/24).
- Themable tokens (visual styles): `CcShapeTheme`, `CcSurfaceTheme`, `CcMotionTheme`, `CcStatusColors` —
  `ThemeExtension`s with a `standard` fallback; widgets read `X.of(context)`, never `CcBaseColors` directly
  (brand marks and illustrations excepted). The app registers them in `createThemeExtensions` (`modules/theme`).
  Shadows: `context.softShadow` / `raisedShadow` / `glowShadow(color)`, or `context.themedShadow(const CcShadowToken(...))`
  for a one-off; never a hand-built `BoxShadow` (`shadowStrength: 0` must turn every shadow off).
- Content cap: `CcMaxWidth.content` (840 dp); scroll views use `padding: CcMaxWidth.insetFor(width)`.
- Landscape tablets: `CcTwoColumn` (check `CcTwoColumn.shouldUse(context)`: landscape and shortest side
  >= 600 dp, so never a phone held sideways); list pages: `CcMultiColumn`.
- Reference windows for tests: `CcReferenceWindows` (phones, foldables, a flip cover with a side cutout, Android
  7"/10", iPad mini / 11" / 13", iPad Split View, landscape, desktop); each carries its system insets
  (`CcReferenceWindow.padding`), and `sideInsets` lists the ones with a side cutout.
- Side insets: foregrounds drawn behind the system bars go in `CcSideSafeArea` (`CcGradientAppBar` does it).
- Window classes: compact < 600, medium 600–840, expanded 840–1200, large 1200–1600, extraLarge ≥ 1600.
