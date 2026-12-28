# Changelog

Changes to the app and workspace (this repository). Dates are `YYYY-MM-DD`. The SDK (`shared/cc_core_sdk`, a git
submodule) keeps its own `CHANGELOG.md` in each package, with its own version numbers; entries here only note when
the app moved to a new SDK commit.

New entries go under `## Unreleased` until the next store release (`docs/CONTRIBUTING.md`).

## Unreleased

- **GitHub app environments**: separate public CI configuration in `<app>-ci`
  from release credentials in `<app>` (QLTC uses `qltc-ci` and `qltc`).
  Keep IDs and app settings in Variables; name the Play upload credential
  `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`. Manual dispatch selects an app.

- **Firebase Apple SDK compatibility**: align the locked FlutterFire plugin set
  on Firebase iOS SDK 13.3.0 after run #205 exposed conflicting native pins.
  Check installed Swift package constraints in the root quality tests before
  starting store builds.

- **OWASP rollout preparation**: verify the backend/emulator on Node 22.24.0;
  add a secret-free Node 22 backend CI gate and verification-only manual dispatch.
  Include root app analysis/tests in Melos gates. Align relay Firebase dependencies
  with the backend; both lockfile audits report zero vulnerabilities.
  Align the runbook to local debug + production CI/CD; no independent staging.
  Symbol secret entry/custody stays with the user; no production data was changed.

- **OWASP P1–P6 (local candidate)**: repair quality gates; add explicit unsigned PR
  compilation, strict distribution signing, Dart obfuscation and encrypted symbol
  custody in CI. Replace the financial callable stub with a transactional mailbox
  trigger, add pending/rejection UI, currency/deletion integration and local migration
  review. Keep command rollout disabled; production/native acceptance and release
  authorization remain separate. Consolidate overlapping OWASP documents.

- **Agent tooling**: add project CodeGraph MCP configuration and lookup skill, index filters, and the upstream
  Ponytail core skill with pinned provenance and setup instructions.

- **Category settings** show the Pop colour icons on their chips.
- **Transaction header on phones** grows to hold the "You are near..." suggestion, so the tab bar no longer covers it.
- **Allocation tab**: the bottom bar's tab reads "Allocation" in English; the page title is unchanged.
- **Investment button**: a single solid fill with a white label, like the other entry forms.
- **Settings values** ("2001", "Mon", ...) sit right beside the arrow.
- **The bar introduces itself once**: on the very first launch the bottom bar stays open; on every later launch it
  opens and settles back after three seconds.
- **No blank band behind the bar**: Allocation and Transaction pages run under the floating bar like Profile does.
- **Date picker message**: the out-of-range text now says to pick a date within the last 3 months (all five languages).
- **Note field grows**: a long note wraps onto new lines with the cursor in view, up to three lines.
- **Wallet cards** that are not selected share the flat fill of the category cards.
- **One submit icon**: every entry form's button uses the same arrow as the page header, in the form's colour, on a
  soft shadow; the investment button's label is white like the others.
- **A navigation bar made of glass**: the bottom bar is now a frosted pill floating over the page. It opens with
  every tab when the app is ready — on the very first launch it stays open, on every later launch it settles
  back to the tab you are on after three seconds; tap it to keep it open, swipe it down to put it away and swipe up — or scroll a page towards its top — to bring it back. The side
  rail on tablets is unchanged.
- **Tasks in a sheet**: the *Tasks* row on Profile no longer unfolds. Tapping it opens a sheet listing each step
  with its icon and name alone — done, or a button that takes you there.
- **Room to breathe on Profile**: the colour icons no longer touch the text beside them, long setting names wrap
  instead of being cut, and a long email or value no longer pushes its row out of shape.
- **Icon spacing on the other screens**: wallets, budget, reports, reconciliation, liability, comments and sign-in
  get the same room between a colour icon and its text as Profile.
- **Chevrons back on the edge**: setting rows keep their arrow at the right edge again, and their description gets
  the full width instead of being cut.
- **Quieter selected tab**: the bottom bar no longer tints the tab you are on; its name is bold and never clipped.
- **Pop icons on every screen**: settings, sheets, budget, report, reconciliation, wallet, liability and sign-in
  screens now use the colour icons, through the SDK's new `CcIconPack`.
- **Theme is Light or Dark**: the *Follow system* choice was removed. Anyone who never picked a mode, or followed
  the system, now gets Light.
- **One appearance row**: Profile picks light/dark and Standard/Pop in a single *Theme* sheet.
- **View more**: the *Help & about* card of Profile is now a single row; tutorial, terms, privacy policy and rating are
  listed in its sheet.
- **Pop on the allocation banners**: the investment and debt banners and the reconcile header link show colour
  icons.
- **Reconcile in dark theme**: plain page background like the other screens, and an outlined totals card with a
  solid confirm button.
- **Sign-in reminder**: the Profile card starts collapsed to its title and opens on tap or by its chevron.
- **Pop controls in 3D**: in Pop, back, close, chevrons, plus, check, copy, filter, radio, check boxes and the
  other control icons are glossy 3D balls in the icon's colour (frosted on coloured buttons) instead of Material
  glyphs; white icons on coloured fills take the colour art too. Standard is unchanged.
- **Tasks card**: Profile lists the onboarding steps (collapsed at first); *Do it now* opens the sheet to submit
  right away, or the entry form on the Transaction tab.

## 2.0.0 - 2026-12-08

- **Pop style**: pick Standard or Pop in Profile. Pop uses colour SVG icons and the Plus Jakarta Sans font on the
  same layouts.
- Theme colours, radii and shadows are themable tokens; SDK moved to the commit with `CcShapeTheme` and friends.

Also in this release, the work since 2026-05-31 (build numbers are assigned by CI,
`docs/tech/development/BUILD.md`).

### Breaking (for contributors)

- **App settings come from `--dart-define`s**, not `.env` files: `env/prod.json` (copy of
  `env/prod.example.json`, generated in CI from GitHub Variables and Secrets), read by `PrjEnv`. `flutter_dotenv`
  and the UAT environment were removed; only the `prod` flavor exists. See `docs/tech/development/CONFIG_ENV.md`.
- **The App Shell reaches features only through `modules/bridge`** (`AppLifecycleProvider`, `MainShellProvider`,
  `RegionalSettingsContract`); every coordinator impl lives there. Cross-feature calls use `*Provider` contracts
  (`FinancialRefreshProvider`, `UserLevelProvider`, `GuidelineProvider`) instead of other features' controllers.
- **Shared entities moved** to `modules/domain_features/lib/core/domain/entities/`; package cycles removed
  (`app_config` no longer depends on `data_config`).
- **The SDK is imported only through its `export_*.dart` barrels**; it no longer depends on `get`, and vendor code
  moved to capability packages (`cc_sdk_firebase`, `cc_sdk_catcher`, `cc_sdk_slack`, `cc_sdk_device`,
  `cc_sdk_phone`). The app injects `CcAnalytics`, `CcCrashReporter`, `CcAppAttestation`, `CcAiClient`,
  `CcFeedbackReporter`, `CcSpeechRecognizer`, `CcLocationService`, `CcPhoneNumberValidator`.
- **Naming rules**: one public type per file, file named after it; canonical folder names (`models/`, `get_x/`,
  purpose-named folders instead of `helper/` / `util/`); `Prj` prefix for app types; `has` prefix for booleans.
- **Dependency injection**: constructor injection everywhere, `getIt` only at the composition root
  (`AGENTS.md` section IV); quick entry uses a controller-owned `QuickEntrySession` instead of mixins.

### Added

- Reusable widgets moved to the SDK, phase 1:
  `showAdaptiveBottomSheet` → `CcAdaptiveBottomSheet.show` (also used by `CcDialogHelper` sheets),
  `revealRowCard` → `CcScrollReveal.reveal`, `ReportCardPair` → `CcTwoColumnPair`,
  `PrjCategoryShimmerList` → `CcShimmerList`, `PrjPageBackground` → `CcGradientBackground.page`.
  The asset-row sizes stay in the app as `AssetCardMetrics`.
- Phase 2 (form widgets): `QuickNumericKeypad` → `CcNumericKeypad`, `PrjQuickAmountChips` →
  `CcQuickValueChips`, `EntryFormContainer` → `CcFormCard`, `EntryFormTwoColumn` → `CcFormTwoColumn`,
  `EntrySubmitButton` → `CcSubmitButton`, `QuickDateRow` → `CcQuickDateRow`, `EntryDatePickerSheet` →
  `CcDatePickerSheet`. `MoneyKeypadPanel` stays as a thin app adapter over `CcKeypadPanel` (translations,
  currency-formatted quick amounts via `QuickAmountValues`). The date picker's month, weekday and button
  texts now come from Flutter's Material localizations; the week still starts on Monday.
- Phase 3 (lists and stats): `BaseAssetListItem` → `CcEditableListItem`, `CompactStatRow` → `CcStatRow`,
  `ProfileSettingsTile` / `ProfileMenuGroup` → `CcSettingsTile` / `CcSettingsGroup`, `SmartEntrySheetHeader` →
  `CcSheetHeader`, `BudgetLimitPieChart` → `CcProgressPie`, `RatingPill` → `CcRatingPill`. Removed the unused
  `RatingBarRow` and its `profile.star_count` string (all five languages).
- Phase 4 (micro-features): new `app_review` (`AppRatingSheet`, `ReviewsSummaryCard`, `ReviewFeedbackSection`,
  set up with `AppReviewOptions`; this app's store ids and feedback tags live in `ProfileReviewOptions`) and
  `language` (`LanguagePickerSheet`) in `cc_micro_features`; `ProfileDeleteConfirmSheet` →
  `DeleteAccountConfirmSheet` in `auth`; the guideline reset confirmation uses
  `CcDialogHelper.showMessageBottomSheet`. Their strings moved to `mf.app_review.*`, `mf.language.*` and
  `mf.auth.delete_*`; 18 app strings that are no longer used were removed from all five languages. The language
  and delete-account sheets take Cancel / OK from Flutter's Material localizations.
- Widget reuse, round 2: `CcPickerSheetFrame` replaces the hand-written
  gradient header + tinted body + Cancel / OK of the date, language, currency, reconciliation guide, report
  filter and receipt source sheets (one header size for all). Birth year, weekly audit day and display name use
  `CcYearPickerSheet`, `CcWeekdayPickerSheet` and `CcTextInputSheet`. `LegalDocumentView` moved to the `web`
  micro-feature as `LegalDocumentPage`; `domain_features` no longer depends on `webview_flutter`.
- Widget reuse, round 3: the nine hand-copied centred confirm sheets
  (wallet, investment, budget limit, liability and transaction delete, reconciliation undo, AI consent, delete
  account) use `CcConfirmSheet`; the SMS region picker opens with `CcAdaptiveBottomSheet` on
  `CcPickerSheetFrame` (capped on tablets like every other sheet); `buildDomainGradientAppBar` is now
  `CcGradientAppBar.create`. Cancel buttons use Flutter's Material label.
- The app shell's `OrientationPolicyScope` moved to `cc_sdk` as `CcOrientationPolicyScope`.
- Multi-screen consistency: two-column layouts now need a shortest side of 600 dp (never a phone held
  sideways); the adaptive test matrix is the SDK's `CcReferenceWindows`, which adds iPad mini / 11" / 13", iPad
  Split View and a sideways foldable; AGENTS.md and the SDK skill list the per-app platform settings (iOS iPad
  orientations without `UIRequiresFullScreen`, no Android manifest lock).
- The main navigation shell runs on the SDK's `CcAdaptiveNavigationScaffold` (bottom bar below 840 dp, rail
  from 840 dp, page state kept across the switch); the shell keeps only the app's tabs, badges, splash and back
  handling. `CcCurvedNavigationMixin` was removed from the SDK.
- `check:imports` rule `file-size`: a source file under `lib/` has at most 300 lines (AGENTS.md rule 16). The 42
  files above it today are frozen in the baseline by their extra lines, so they may shrink but not grow.
- `melos run check:imports` (`scripts/check_imports.dart`): import boundaries, package cycles, naming and DI rules,
  run first in CI. Existing debt is frozen in `scripts/check_imports_baseline.txt`.
- CI release pipeline on push to `qltc`: Android AAB to Google Play alpha, iOS IPA to TestFlight
  (`docs/CICD_SETUP.md`). Firebase App Distribution was removed.
- Adaptive layouts: one scale curve (`CcScale`), navigation rail on wide windows, two columns on landscape
  tablets, three-column lists, one orientation policy for phones and tablets.
- AI Smart Entry: text, voice, receipt photo and multi-image parsing, location-based suggestions, AI financial
  advice; a Profile switch gates Gemini.
- Forced app update driven by Firebase Remote Config.
- Privacy policy page; deleting the account also deletes its cloud data.
- Caught repository errors are reported to Crashlytics and Slack.

### Changed

- Upgraded to Flutter 3.50 and AGP 9 with built-in Kotlin; iOS builds with Xcode 27.2 / iOS 27 SDK in CI.
- The whole book is kept in the primary currency, with exact math.

### Fixed

- A liability repayment or collection can no longer exceed what is still owed; payments work against synthetic
  liabilities; a missing liability record no longer crashes.
- Deleting a transaction now syncs to the cloud; guest data is discarded before signing in to cloud data.

## 2026-05-31 — Dependency injection revamp (micro-packages)

### Breaking

- **Architecture**: DI moved to the **Injectable micro-package** pattern. Each package is a self-contained DI unit
  that the app shell wires in.
- **Naming**:
  - One DI entry point per package, at `lib/core/di/di.dart`, method `initMicroPackage()`.
  - One locator name, `getIt`, shared by all packages.
  - Removed module-specific locators (`ccSdkLocator`, `appConfigLocator`, `getItData`).
- **Initialization**:
  - The app shell's `initializeDependencies()` (`lib/core/di/di.dart`) now registers every micro-package.
  - `@InjectableInit` uses `externalPackageModulesBefore` to resolve dependencies across packages.

### Fixed

- Registration conflict for `CcNetworkHelper`.
- Missing-dependency warnings for third-party types (`Dio`, `SharedPreferences`), using `ignoreUnregisteredTypes`.
- `PaginatedResponse` build warning (missing `part` directive and `@JsonKey` mappings).

## 2022-10-28 — Version 30

No notes were recorded for this release.
