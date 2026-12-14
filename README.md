# Sổ Sách Xịn — Personal Finance Super App

**Sổ Sách Xịn** (Quản Lý Tài Chính) is an offline-first personal finance app built on a **Hybrid-Modular Super App**
architecture (Clean Architecture + SOLID), organised as a Melos workspace of independent packages rather than one
monolith. The philosophy: *smart, effective, and disciplined spending*.

- Product spec and roadmap: [Business Requirements](docs/BUSINESS_REQUIREMENT.md)
- Architecture rulebook (read first): [`AGENTS.md`](AGENTS.md)

## What the app does

| Area | Features |
|---|---|
| Transactions | Expense, income, wallet transfer and investment entry; custom keypad, quick-amount chips, smart suggestions |
| Smart Entry (AI) | Text and voice input with on-device parsing where supported, plus Gemini for cloud parsing and receipts. Clear single entries prefill an editable form. Unclear or multiple entries open a preview with batch save for Expense and Income. |
| Wallets | Liquid wallets (cash, bank, e-wallet), investment wallets with ROI, emergency fund |
| Reconciliation | Weekly audit: compare book vs. actual balance, auto-create adjustment slips, history and undo |
| Budgets | Per-category monthly limits, threshold notifications, anomaly detection, budget insights |
| Debts | Separate Borrow (vay nợ) and Lend (cho mượn) flows, payments linked to wallets, repayment reminders |
| Reports | Weekly / monthly / yearly trends, category spending, financial runway, AI financial advice |
| Levels | LV1 → LV3 progression that unlocks Investment and Debt/Loan based on reconciliation streak, budgets and cash flow |
| Account & data | Phone / Google / Apple sign-in, guest mode, Hive local storage with automatic Firestore sync |

**Planned:** A Grok-inspired Financial Assistant will accept text, dictation and images, check the book and
record eligible income or expenses directly from chat. The plan includes the signed-in website and
Android/iOS home-screen entry points. [Implementation plan](docs/business_requirements/financial-assistant.md) ·
[Platform plan](docs/business_requirements/financial-assistant-platforms.md) ·
[Sequence diagram](docs/business_requirements/financial-assistant-sequence.md)

### Data & sync model

- Every save goes to local Hive storage first, so entry is instant and works offline.
- After each local write the repository calls `FinancialDataSyncService.syncAll()` (fire-and-forget, coalesced).
  Sync also runs when connectivity returns and on sign-in.
- The Profile tab shows the sync status and lets the user trigger `syncAll()` manually.
- Guests are local-only: nothing is uploaded until they sign in.

## Architecture

Four layers plus a bridge (`AGENTS.md` rule 1):

1. **App Shell** (`lib/`) — pure orchestrator: boot sequence, DI wiring, routing. No business logic or feature UI.
2. **Domain Features** (`modules/domain_features/`) — app-specific business verticals (transaction, wallet, budget,
   reconciliation, report, ...). This is where most of the code lives.
3. **Micro-Features** (`shared/cc_micro_features/`) — project-blind, reusable verticals (app review, app update,
   auth, biometric, crash log viewer, language picker, messaging, splash, web) that can be dropped into another app unchanged.
4. **Shared Core** (`shared/cc_core_sdk/`, git submodule) — network, failures, logging, design system, mixins, and
   optional capability packages (Firebase, Slack, device plugins, ...).
5. **Bridge** (not a layer; the connection between them) — cross-module contracts so features never depend on each
   other's concrete classes:
   - `cc_bridge/` holds the contracts (`*Coordinator`, `*Contract`, `*Provider`), e.g. `SessionContract`.
   - `modules/bridge/` is the App Shell's only gateway to features: `AppLifecycleProvider` (post-boot tasks:
     user level, data services, sync, reminders, crash-log upload), `MainShellProvider` (tab pages, badges,
     refresh), `RegionalSettingsContract`, and every coordinator impl. The two are different
     packages with different jobs, not duplicates.

Presentation layers may use Bloc or GetX per feature; the core SDK and bridge stay state-management agnostic.

### Dependency rules (summary)

- `cc_micro_features` and `domain_features` must not import `lib/` or `modules/data_config`.
- `cc_micro_features` must not import `domain_features`.
- `domain/` and `data/` never import `presentation/`.
- Each feature defines its own `Repository` interface in `domain/` and implements it in its own `data/`; the
  implementation is injected through DI.

The full, authoritative list is in [`AGENTS.md`](AGENTS.md).

## Project structure

```
flutter-get-starter-template/
├── lib/                          # App Shell: main*.dart, DI assembly, router, navigation bar
├── modules/
│   ├── domain_features/          # Business verticals: wallet, transaction, budget_limit, budget_allocation,
│   │                             #   reconciliation, liability, report, category, profile (+ user_level),
│   │                             #   comment, notification, firestore (sync), guideline, crashlog,
│   │                             #   examples (demo only)
│   ├── data_config/              # App-wide data infrastructure (Dio/Retrofit setup, exchange rates)
│   ├── app_config/               # Env management (PrjEnv), storage, DI discovery
│   ├── bridge/                   # App Shell gateway to features (shell contracts, coordinator and provider impls)
│   ├── theme/                    # Colors and typography (PrjColors, PrjTextStyle, createLightTheme / createDarkTheme)
│   └── message/                  # i18n strings (en.json, vi.json, PrjLocaleKeys)
├── shared/
│   ├── cc_micro_features/        # app_review, app_update, auth, biometric, crash_log, language, messaging, splash, web
│   └── cc_core_sdk/              # GIT SUBMODULE: cc_sdk, cc_sdk_ui, cc_mixin, cc_sdk_data (core), plus
│                                 #   cc_sdk_firebase, cc_sdk_catcher, cc_sdk_slack, cc_sdk_device, cc_sdk_phone
├── cc_bridge/                    # Project-blind cross-module contracts (Coordinators, SessionContract)
├── docs/                         # Onboarding, contributing, AI context, CI/CD, docs/tech (build, env, diagrams)
└── scripts/                      # Firebase setup and run scripts
```

## Naming convention (suffix-first)

`*_entity.dart`, `*_usecase.dart`, `*_repository.dart` / `*_repository_impl.dart`, `*_model.dart`, `*_page.dart`,
`*_bloc.dart` / `*_cubit.dart`, `*_state.dart` / `*_event.dart`; files are `lower_snake_case`, named after the type
they declare. Full rules: `AGENTS.md` rule 12.

## Quick start

```bash
git submodule update --init --recursive   # first clone only: fetch shared/cc_core_sdk (see note below)
melos bootstrap                            # bootstrap the workspace
melos run setup:firebase                   # generate local Firebase config from templates
melos run gen                              # build_runner: DI and serialization code
melos run analyze
melos run test
```

After the first clone, the SDK submodule stays on its `main` branch: update it with
`git -C shared/cc_core_sdk pull`, not `git submodule update` (see "Submodule branch rule" in `AGENTS.md`).

Current Flutter targets are Android and iOS. Website Assistant support is planned in the dashboard.

Run the app (flavor `prod`, entry `lib/main_prod.dart`):

```bash
flutter run -d <device> --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

Copy `env/prod.example.json` to `env/prod.json` (git-ignored) and fill in your own values before the first run.
The values are compiled in as `--dart-define`s and read only by `PrjEnv` (`modules/app_config`); `initEnv()` hands
the SDK its share through `CcSdkConfig`. In CI the file is generated from GitHub Variables and Secrets
(see `docs/CICD_SETUP.md`).

## Documentation map

- [`AGENTS.md`](AGENTS.md) — canonical architecture and workflow rules (also used by AI agents)
- [Business Requirements](docs/BUSINESS_REQUIREMENT.md) — topic index, roadmap and links between requirements
- [`docs/onboarding.md`](docs/onboarding.md) — new-developer fast path
- [`docs/AI_CONTEXT.md`](docs/AI_CONTEXT.md) — rationale behind the architecture
- [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md) — PR checklist and doc-sync obligations
- [`docs/CICD_SETUP.md`](docs/CICD_SETUP.md) — CI pipeline, secrets, release to Google Play / TestFlight
- [`docs/tech/development/`](docs/tech/development/) — local builds (`BUILD.md`), env settings (`CONFIG_ENV.md`), tips
- [`CHANGELOG.md`](CHANGELOG.md) — app changes; the SDK keeps its own `CHANGELOG.md` per package
