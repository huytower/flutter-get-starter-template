# AI Context - Sổ Sách Xịn (Flutter Hybrid-Modular Super App)

An offline-first personal finance app built on **Clean Architecture** and **SOLID principles**, with reusable
packages for core SDK, UI, and feature modules. The [business requirements](BUSINESS_REQUIREMENT.md) describe
current behaviour and the product roadmap.

**The actionable rulebook lives in `/AGENTS.md`** (repo root) — read it first. This document is the deeper
narrative/rationale layer: *why* the architecture looks this way, the full project-structure reference, and
detail that doesn't belong in a rule list. If anything here appears to contradict `AGENTS.md`, `AGENTS.md` is
authoritative — treat the discrepancy as a bug in this file and flag it rather than following the older text.

## Why the layers are split this way

The project is divided into layers so that features can be moved, replaced, or extracted into a different app
without code changes elsewhere (`AGENTS.md` rules #1–#5 state the resulting import-boundary laws):

- **App Shell** (`lib/`) is a pure orchestrator on purpose — if it accumulated business logic, every feature
  would become entangled with app-specific glue code, defeating the "Super App" premise of reusable verticals.
- **Domain Features vs. Micro-Features** is a reusability boundary, not a folder-naming preference: anything
  that assumes *this specific app* (its wallet/budget/transaction domain) belongs in `domain_features`; anything
  that could be dropped into an unrelated app unchanged (auth, biometric, crash reporting UI) belongs in
  `cc_micro_features`.
- **Dependency Inversion** (each feature defines its `Repository` interface in `domain/` and implements it in its own
  `data/`; see `AGENTS.md` rule 2 for the few cases implemented in `data_config` or `lib/`) exists so the same feature package can be pointed at a different backend per app without touching feature
  code.
- **State-management agnosticism in the core** exists because the template deliberately supports both Bloc and
  GetX in `presentation/` — baking either into `cc_core_sdk` would force every consuming app onto one choice.
  The historical incident that motivated the strict `domain`/`presentation` layer-purity rule (rule #5): the
  `auth` feature once leaked a Bloc-shaped event type across that boundary, which is why cross-layer streams now
  use a sealed `*Status`/`*Entity` domain type (see `PhoneAuthStatus`) instead.

## Full project structure (reference)

```
flutter-get-starter-template/
├── lib/                          # App Shell (Pure Orchestrator)
│   ├── core/                     # Core app logic (Global DI, Root Routing)
│   ├── data/                     # Project-specific data (Impl, Adapters)
│   ├── presentation/             # Shell UI (NavigationBar, Root Scaffold)
│   └── main*.dart               # Entry points
├── modules/domain_features/      # Business Verticals (Vertical Features)
│   └── lib/features/            # wallet, transaction, budget_limit, budget_allocation, reconciliation,
│                                #   liability, report, category, profile (+ user_level), comment,
│                                #   notification, firestore (sync), guideline, crashlog, examples (demo only)
├── shared/cc_micro_features/     # Global Legos (Micro-Features)
│   └── lib/features/            # app_review, app_update, auth, biometric, crash_log, language, messaging, splash, web
├── shared/cc_core_sdk/           # Shared Core (Engine) — GIT SUBMODULE
│   ├── cc_sdk/                  # Core SDK (network, device, logging, capability interfaces)
│   ├── cc_sdk_ui/               # UI component library (CcContextExtension)
│   ├── cc_mixin/                # Behavior-only mixins
│   ├── cc_sdk_data/             # Core data entities/models, CcFailure hierarchy
│   └── cc_sdk_firebase/, cc_sdk_catcher/, cc_sdk_slack/, cc_sdk_device/, cc_sdk_phone/
│                                #   Capability packages (vendor implementations of core interfaces)
├── cc_bridge/                   # Bridge contracts (Coordinators, SessionContract) — root level
├── modules/                      # App-specific modules
│   ├── app_config/              # Configuration (PrjEnv), Storage
│   ├── bridge/                  # App Shell gateway to features: shell contracts, every coordinator impl,
│   │                            #   and the *Provider impls (AppLifecycleProvider, MainShellProvider, ...)
│   │                            #   Distinct from cc_bridge — not a duplicate.
│   ├── data_config/             # App-wide data infrastructure (Dio/Retrofit setup, exchange rates)
│   ├── message/                 # i18n/localization (PrjLocaleKeys)
│   └── theme/                   # Theming system (PrjColors, PrjTextStyle)
└── docs/                        # Documentation
```

Most packages under `modules/`, `shared/`, and `cc_bridge/` have a package-scoped `AGENTS.md` (what's distinctive
about the package) and/or a `README.md` (its technical API surface). Not every package has both (for example
`modules/bridge` has neither), so check which exist before making non-trivial changes inside a package.

## Multi-screen & orientation support (detail)

Window size classes, scaling and the `context.resp*` API are covered in `AGENTS.md` rule #9.

**Orientation policy** (one rule, applied in Dart on every platform): screens whose shortest side is < 600 dp
(phones, foldable cover screens) are portrait-only; larger screens (tablets, unfolded foldables, desktop/web)
rotate freely. `CcOrientationPolicy.apply` implements it; `main.dart` applies it before the first
frame and `CcOrientationPolicyScope` (`cc_sdk`, in `MaterialApp.builder`) re-applies it on every window size change, e.g. a
foldable opening or closing. Platform configuration backing it:

- **Android**: no `screenOrientation` in `AndroidManifest.xml` — a manifest lock would also lock tablets on
  Android ≤ 15, and Android 16+ ignores it on screens ≥ 600 dp anyway (`targetSdk` 37).
- **iOS iPhone**: Portrait only in `Info.plist` (iPhones are always below 600 dp shortest side).
- **iOS iPad**: all orientations supported (Portrait, PortraitUpsideDown, LandscapeLeft, LandscapeRight).
- Branch layout on width (`CcWindowSizeClass` / `CcAdaptiveBuilder`) and vertical room (`CcWindowHeightClass`),
  not on orientation; `context.isPortrait` / `context.isLandscape` remain for the rare orientation-specific case.
- Landscape is worth deliberately designing for on data-heavy screens (dashboards, tables, charts), not just
  tolerating.

## Smart Entry and the planned Financial Assistant

Smart Entry lives in the transaction feature. The form controller owns the `QuickEntrySession`, which applies
clear parse results to form fields. `QuickEntryResultDelivery` opens a preview for unclear or multiple
results. Expense and Income can save from that preview.

The [planned Financial Assistant](business_requirements/financial-assistant.md) will own a standalone
chat page. Use local history and date checks before sending eligible writes through `CreateTransactionUseCase`.
Read back the saved transaction before confirming in chat and pass its ID to the typed Report route.
Keep reusable chat UI in `cc_micro_features` and app-specific task handling in `domain_features`.
For the [planned website and home-screen widgets](business_requirements/financial-assistant-platforms.md),
adapt platform input and navigation at the host boundary. Preserve the same task and verification rules.
Website recording depends on a shared book and authoritative write path. The widget opens the foreground mobile chat.

## Data persistence and sync

Local-first: Hive (`hive_ce`) is the source of truth on device; Firestore is the cloud copy.

- Every repository write saves locally, then calls `FinancialDataSyncService.syncAll()` fire-and-forget.
  Concurrent requests are coalesced into at most one extra pass.
- `syncAll()` also runs when connectivity returns with pending records, and during the sign-in / account-switch
  handshake (push the same account's pending records, then pull and merge from Firestore).
- The Profile tab sync indicator exposes a manual `syncAll()` for when records are pending; it is a safety net,
  not the main path.
- Guests are local-only; guest-owned records are discarded on sign-in and never uploaded.

## Key technologies

- **DI**: `get_it` (service locator) + `injectable` (codegen, v3.0+), Micro-Package pattern. Your own classes use
  `@injectable` / `@lazySingleton` (`@LazySingleton(as: X)` for an interface) on the class itself. `@module` (with
  `@preResolve` where needed) is only for third-party types you cannot annotate, and eager `@singleton` is
  reserved for cheap objects; heavy services stay lazy (`AGENTS.md` rule 6). The concrete file/method/locator
  conventions are in `AGENTS.md` section IV.
- **State management**: no lock-in. Every `cc_core_sdk` package, `cc_bridge`, and every `domain/` and `data/` layer
  stay agnostic; `presentation/` layers choose Bloc or GetX per feature (`AGENTS.md` rule 3).
- **Current targets**: Android and iOS. The repository's adaptive tests include wide windows. The
  [planned website and OS widgets](business_requirements/financial-assistant-platforms.md) have separate acceptance checks.
- **Melos workspace**: scripts are defined once, in root `pubspec.yaml`'s `melos.scripts` — melos 8.10.0 reads
  scripts from `pubspec.yaml`, not `melos.yaml`. Keep `melos.yaml` free of a `scripts:` section to avoid drift
  between two divergent script definitions.

## SOLID, applied

- **Single Responsibility**: each class/module has one reason to change — this is why `build()` methods get
  split into `_buildHeader`/`_buildListItem`/etc. (`AGENTS.md` rule #16): a change to the header shouldn't force
  a diff touching the list item too.
- **Open/Closed**: extend via new implementations behind existing interfaces, not by modifying shared code paths.
- **Liskov Substitution**: any `Repository` implementation must be swappable for another without breaking the
  UseCase that depends on it — this is what makes the dependency-inversion rule (`AGENTS.md` rule #2) work in
  practice.
- **Interface Segregation**: prefer several small `Repository`/`Coordinator` interfaces over one broad one that
  forces unrelated features to depend on methods they don't use.
- **Dependency Inversion**: depend on abstractions (`domain/repositories/*.dart`), never on a concrete
  `*_repository_impl.dart` from another module.

## See also

- `/AGENTS.md` — canonical rulebook (read first).
- `docs/onboarding.md` — new-developer fast path.
- `docs/CONTRIBUTING.md` — PR checklist, doc-sync obligations.
- `shared/cc_micro_features/feature_template.md` — full copy-pasteable file templates for a new feature.
