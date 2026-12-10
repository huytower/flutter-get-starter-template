# Project Analysis — Sổ Sách Xịn (code vs. `BUSINESS_REQUIREMENT.md`)

> **Snapshot:** first analysed on branch `qltc` @ `768d3222` (2026-12-09); **refreshed 2026-12-10** against branch
> `claude/project-analysis-b4687e` @ `413f1014` (all fixes below are in it and merged to `qltc`). SDK submodule
> `cc_core_sdk` @ `e51a167` (`main`, matches the recorded pointer). Requirements source: `docs/BUSINESS_REQUIREMENT.md`
> (BRD). Rules source: `AGENTS.md` and
> `.claude/skills/flutter-core-sdk/SKILL.md`.
>
> **Method:** every rule quoted below was checked in the code (file and line given). Nothing was built or run on a
> device. The deleted import checker (`scripts/check_imports.dart`, last version before commit `3c2858f7`) was run
> read-only from a scratch folder against the current tree.

## 1. Summary

The product described in the BRD is largely real: the level system, audit cycles, reconciliation with rollback and
undo, the closed-period lock, budget edit policy, runway, smart suggestions, AI quota and the offline-first sync all
match the document, often down to the constant. Package boundaries are clean: the old checker finds **no import,
layer, cycle, controller or DI-root violation** in 1,179 files.

The risks are elsewhere:

> **Status (2026-12-10).** Fixed in code, each with tests: F1, F3, F4, F10 (pull side), F11 and the first half of
> F12. The BRD was corrected to match the code for F2, F7, F8, F9 and the ROI formula, and it now says [Done] for
> debt reminders, deletes reaching other devices and the incremental pull. Two BRD rules were also corrected after
> the product owner's answers: **there is no 30-day edit limit** (an entry can be edited or deleted while it is not
> reconciled; the Report tab only decides which entries are listed) and **the "Weekly" window is 28 days
> everywhere**. Still open: F5, F6 (files to split; the import checker will **not** be restored), the read-cost half
> of F10 and the rest of F12. Operations done: the `relaySlack` function is deployed with both secrets, and the
> Firestore rules allow `deletions`. Operations left: release a build without webhooks. The Slack webhooks
> (#crash, #user_feedback) are **kept, not revoked**, by decision.

| # | Finding | Severity | Status |
|---|---|---|---|
| F1 | Debt/loan due-date reminders are never scheduled | **High** | **Fixed** (code + tests) |
| F2 | Deleting a budget only archives it; BRD said it removes every same-category/same-name budget | **High** | **BRD corrected** to "delete = archive"; code unchanged |
| F3 | Deletes made on one device never reach another device | **High** | **Fixed** (tombstones); Firestore rules published |
| F4 | Slack webhook URLs are compiled into the app binary | **High** | **Fixed and deployed**; webhooks kept on purpose (not revoked) |
| F5 | Emergency Fund ebook still a placeholder URL | **High** | **Open** (release blocker) |
| F6 | Import checker deleted; 11 files break rule 16 / file = type | Medium | **Fixed**: checker stays removed (decided); all 11 files split (`cc_navigation_rail.dart` in the SDK submodule, PR #31) |
| F7 | BRD contradicts itself on deleting an investment position | Medium | **BRD corrected** |
| F8 | BRD's 500,000,000 cap is not in the code | Medium | **BRD corrected** |
| F9 | Guest prompts fire after 6 records, not 8 | Medium | **BRD corrected**; code unchanged |
| F10 | Pull reads every document; every repository read loads the whole box | Medium | **Pull fixed** (incremental); box reads open |
| F11 | Business rules enforced only in presentation | Medium | **Fixed** (wallet delete); transaction window resolved by a BRD correction |
| F12 | Smaller defects and drift | Low | **Partly fixed** |

## 2. What the codebase is

| Package | Role | Size (hand-written `lib/` Dart) |
|---|---|---|
| `lib/` | App Shell: boot, DI, router, navigation bar | 25 files |
| `modules/domain_features` | All finance features | 605 files, ~59k lines (the file splits added files, not code) |
| `modules/app_config` · `data_config` · `bridge` · `theme` · `message` | Env/storage · exchange rates · shell gateway · colours/type · i18n (5 languages) | 76 files |
| `shared/cc_micro_features` | auth, app_update, crash_log, splash, web (+ unused biometric, messaging) | 97 files |
| `shared/cc_core_sdk` (submodule, v2.0.0) | 9 packages: core, UI, mixins, data, 5 capability packages | 278 files, 93 tests |
| `cc_bridge` | Project-blind contracts | 4 files |

- **Boot** follows `AGENTS.md` rule 6: `lib/main.dart:55` runs Firebase, DI, Hive and localization in one `Future.wait`.
- **SDK** passes the second-domain test: the only finance words in `cc_core_sdk/*/lib` are two doc-comment examples
  (`cc_confirm_sheet.dart:20`, `cc_sheet_spotlight.dart:12`). Dependency budget: `cc_sdk` 12 dependencies,
  `cc_sdk_ui` 4, `cc_sdk_data` 3; all packages at `2.0.0`.
- **Tests:** 79 test files in `domain_features`, 5 in micro-features, 1–3 in each other package.

## 3. BRD rules verified as implemented

These match the code exactly; no action needed.

| BRD rule | Where in code |
|---|---|
| LV2 = streak ≥ 2 + 6 LV1 tasks; LV3 = 3 fixed budgets + streak ≥ 4 + positive month; levels not sequential; never decrease; VIP shows 3 | `core/domain/entities/user_level_status_entity.dart:34-67`, `profile/user_level/domain/usecases/get_user_level_status_usecase.dart` |
| Streak = longest run of consecutive audit cycles, restarts on audit-day change | `reconciliation_streak_calculator.dart`, `since = weeklyAuditDayChangedAt ?? levelFeatureAnchorAt` |
| Audit cycle = 7 days ending on the audit day; one reconciliation per cycle; audit-day change re-opens | `reconciliation_period_utils.dart` `auditCycleOf`, `get_reconciliation_availability_usecase.dart` |
| Reconciliation: adjustments per mismatch, rollback on failure, guard against double submit | `perform_reconciliation_usecase.dart` |
| Audit reminders at 09:00 | `check_audit_reminder_usecase.dart:31` |
| No edit time limit, transfers not editable, reconciled legs locked | `update_transaction_usecase.dart`, `delete_transaction_usecase.dart`, `reconciled_period_lock.dart` |
| Budget: near ≥ 80%, over only when spend > limit, tiers 120/150/200% | `budget_limit_stats_entity.dart:58-88` |
| Budget limit locked after day 7 or once spent this month | `budget_limit_edit_policy.dart` |
| Runway: fixed budgets else average over 1–4 months, whole days split into 30-day months, 12/6/3-month status | `get_financial_runway_usecase.dart` |
| Chart windows: weekly 4 × 7 days, 3-month, 12-month | `report/domain/usecases/trend_window.dart` |
| AI: 5 calls/day in release, unlimited in debug; ≤ 5 images; ≤ 20 transactions per parse | `ai_fallback_preference_datasource.dart:16-21`, `quick_entry_batch_session.dart:22`, `parse_smart_entry_usecase.dart:37` |
| Suggestions: 06–10 / 11–14 / 18–21; 150 m radius | `time_based_suggestion_helper.dart:8-11`, `location_suggestion_helper.dart:5` |
| Guest prompts at 8 / 15 records; backup reminder after 14 days | `guest_login_prompt_service.dart:25-26`, `check_cloud_backup_reminder_usecase.dart:29` (but see F9) |
| VIP stored apart: `hasVip` Hive field 14, `hasPaidVip` field 32 | `prj_app_storage.dart:107,191` |
| Exchange rates only from Frankfurter | `data_config/.../exchange_rate_repository_impl.dart:28` |
| Languages vi, en, ko, ja, zh | `message/lib/prj_localization.dart:21-26` |
| Soft-deleted transactions excluded from every read | `transaction_repository_impl.dart:30-42` |
| Deletes queued while offline, pull skips queued deletes | `firestore/pending_cloud_deletes.dart`, `financial_data_sync_service.dart:832` |

## 4. Findings

### F1 — Debt/loan reminders are never scheduled · High

> **Fixed.** The form's "remind me" box was never read on save (it was a UI-only switch, not missing). Now:
> `RecordLiabilityPaymentUseCase` stores the entered `LiabilitySchedule` (due date(s) + reminder flag) on a new
> borrowing / lending; `ScheduleLiabilityRemindersUseCase` replaces a loan's reminders on every call and honours
> the Profile "Reminder" switch; `LiabilityReminderSync.syncAll()` runs at launch, after a save and when the
> Profile switch changes (which now also re-runs the audit reminder check); deleting a loan cancels its
> reminders, and a paid-off loan has none. Tests: `liability_reminder_plan_test.dart`, the schedule group in
> `record_liability_payment_simulation_test.dart`.

BRD §6 *Debt & Loan*: "Reminders (optional per record, 09:00 local): installment — 1 day before each due date; lump
sum — 30, 7 and 1 day before".

- `ScheduleLiabilityRemindersUseCase` (`liability/domain/usecases/schedule_liability_reminders_usecase.dart`)
  implements exactly that, but **nothing calls it**: its only references are its own file and the generated DI module.
- `LiabilityEntity.reminderBeforeDueDate` defaults to `false` and **no presentation file sets it**, so there is no
  toggle for the user either.
- There is also no cancel path when a debt is paid off or deleted.

**Fix (code):** add the reminder switch to the borrow/lend forms, call the use case after create/update/payment,
cancel on delete and when the outstanding balance reaches 0. **Or (doc):** mark it [Undone] in the BRD.

### F2 — Budget delete only archives · High

> **BRD corrected:** deleting a budget is documented as archive (`hasClosed`); the unused hard-delete method is
> still in the repository.

BRD §6 *Budget Change Rules*: "Deleting a budget removes **every budget with the same category or the same name**
… and the delete reaches the cloud".

- The UI path is `budget_limit_list_page.dart:184` → `BudgetLimitController.deleteBudget` →
  `DeleteBudgetLimitUseCase`, which only sets `hasClosed: true` on **that one budget** (archive, kept and synced as an
  update).
- The behaviour the BRD describes is `BudgetLimitRepositoryImpl.deleteBudget` (`budget_limit_repository_impl.dart:97`):
  hard delete of all same-category / same-name budgets plus `PendingCloudDeletes`. **No production code calls it.**
- Effects today: "delete and recreate" leaves the archived budget in storage and in Firestore next to the new one;
  `GuestLoginPromptService` counts archived budgets as records (`box.length`).

**Decision needed:** either the use case should call `deleteBudget` (BRD is right), or the BRD should say "delete =
archive" and the [Planned] "name every budget it will remove" item should be dropped.

### F3 — Deletes do not propagate between devices · High

> **Fixed** with tombstones in one collection instead of a `deletedAt` field on four models: flushing a queued
> delete first writes `users/{uid}/deletions/{collection}_{id}` and then deletes the document
> (`PendingCloudDeletes.flush`); every pull first runs `RemoteDeletionApplier`, which drops the matching local
> wallet / category / loan / reconciliation / budget unless it has unsynced changes or was edited after the delete.
> `deletions` is in `SyncedCollections` (erased with the account). Tests: `remote_deletion_applier_test.dart`,
> `pending_cloud_deletes_test.dart`. **Needs:** the Firestore rules must allow the user to read/write
> `users/{uid}/deletions` — **done**: the rules were published on 2026-12-10 with `/deletions/{docId}` inside
> `/users/{userId}`. A delete made before this release left no tombstone,
> so it does not reach other devices.

`_pullAndMerge` (`financial_data_sync_service.dart:815-853`) only inserts missing records or overwrites older ones. A
document deleted in Firestore by device A stays forever on device B (its local copy is `synced`, so B never re-pushes
it, and B never removes it).

Concrete case: undo a reconciliation on the phone → the tablet still has it, so on the tablet the cycle stays closed,
its transactions stay locked, and the streak still counts it. Same for deleted wallets, budgets, categories and
liabilities. The BRD (§5 "Deletes reach the cloud") is true for the cloud and the same device only.

**Fix:** tombstones (a `deletedAt` field, as transactions already have) for every synced collection, or a remote-id
reconciliation step on pull. Say in the BRD which one applies.

### F4 — Slack webhook URLs ship inside the app · High

> **Fixed and deployed** (`relaySlack`, `asia-southeast1`, both secrets set; the deploy only warned that no container
> image cleanup policy exists yet). Slack stays (ratings, feedback and crash alerts), but the app no longer
> holds a webhook: `RelayFeedbackReporter` / `RelayCrashReporter` call the `relaySlack` Cloud Function
> (`functions/`, App Check enforced, channel + length validated, per-instance rate cap, `maxInstances: 3`),
> which holds the two webhooks as secrets. `PrjEnv`, `env/prod.example.json`, the CI action and the workflow no
> longer mention them. **Left to do:** ship an app build without webhooks. **Decision (2026-12-10): the #crash and
> #user_feedback webhooks are kept, not revoked.** Their URLs stay inside the published alpha / TestFlight builds, so
> anyone who extracts one can post to those channels; rotate it only if that is abused (the webhook URLs were also
> pasted in a chat, so rotate them if that chat is not private).

`SLACK_CRASH_WEBHOOK_URL` and `SLACK_FEEDBACK_WEBHOOK_URL` are `--dart-define`s (`env/prod.example.json`, CI action
inputs) used client-side by `cc_sdk_slack`. Anything compiled into a release binary can be extracted; anyone holding
the URL can post into those channels. Move the posting behind a server (e.g. a Cloud Function) or accept and rotate.
`ENABLE_LOGGER` / `ENABLE_LOGGER_DIO` default to `true` in the same example file; check the CI values for release.

### F5 — Emergency Fund ebook is still a placeholder · High (known)

`core/constant/emergency_fund_constants.dart:5` → `https://example.com/terms-of-service`. Opening it satisfies the
"ebook viewed" unlock condition. Confirmed still open, as the BRD's release-blocker list says.

### F6 — The boundary checker is gone, rules are review-only · Medium

> **Fixed (2026-12-10).** Decision: the import checker is **not** restored (rules stay review-only, as
> `AGENTS.md` §VI says). All 11 files were split by hand with no behaviour change: widgets moved into their
> own files (`ProfileUserInfo`, `ProfileSyncStatusIcon`, `ProfileAccountActions`, `ProfileFooter`,
> `CategorySettingsList`, `AddLiquidLockedBalance`, `AddLiquidTypeSelector`, `TransactionTabToggleAction`,
> `ReportFilterChip`, which also replaces two near-identical chip builders), controller flows moved into
> extensions (`ProfilePickers`, `ReconciliationAmountInput`, `ReconciliationCountedSummary`), the text-style values
> into `PrjTextStylePresets` and `PrjPopControlKind` into its own file. Every file is now under 300 lines.
> **Also split (2026-12-10):** `financial_data_sync_service.dart` (938 to 300), `lend_form_controller` (515 to
> 291), `borrow_form_controller` (485 to 271; their shared repayment and submit logic is now two mixins) and
> `wallet_controller` (387 to 237; wallet writes moved to `WalletMutations` and `WalletEdits`).
> Also split: `expense_form_controller` (1026 to 295), `investment_form_controller` (566 to 295),
> `income_form_controller` (530 to 272) and `report_controller` (495 to 292).
> `cc_navigation_rail.dart` (328 to 202) was split in the `cc_core_sdk` submodule (PR #31, merged), which had to
> be changed and pushed in its own repository. Files outside the F6 list that were split too:
> `firebase_auth_repository_impl` (1035 to 252), `quick_entry_parser_helper` (640 to 203),
> `generate_ai_financial_advice_usecase` (468 to 190), `add_liquid_sheet_controller` (370 to 271) and
> `quick_entry_session` (368 to 300), `currency_selection_content_sheet` (412 to 257), `ai_prompts` (374 to 189),
> `currency_conversion_service` (362 to 274), `budget_allocation_controller` (330 to 257), `transaction_controller`
> (328 to 291) and `transaction_model` (306 to 244). No file under `lib/` outside the SDK submodule is over 300 lines
> any more except data tables such as `category_seed.dart`, `money_constants.dart` and `quick_entry_alias_dataset.dart`,
> which are data, not logic.

Commit `3c2858f7` (2026-12-05) removed `scripts/check_imports.dart`, its baseline and the `check:imports` melos script;
the CI quality gate now runs only `gen`, `analyze`, `test`. `AGENTS.md` §VI on `qltc` already says so ("no script
enforces these; they are checked in review"), and rule 16 now makes 300 lines a hard limit.

Running its last version against the code at the first snapshot:

- **0 violations** of the architecture rules (`sdk-barrel`, `project-blind`, `layer-purity`, `package-cycle`,
  `shell-via-bridge`, `feature-controller`, `di-composition-root`, …).
- **11 new regressions** since removal: 10 files over 300 lines (`profile_info_card.dart` 522, `profile_page.dart`
  419, `profile_controller.dart` 410, `category_settings_page.dart` 397, `reconciliation_controller.dart` 366,
  `add_liquid_sheet.dart` 350, …) and one file with two public types (`theme/.../prj_pop_control_shape.dart`).
- Frozen legacy debt at removal: 44 cross-feature controller uses in 31 files, 94 `getIt` calls outside the
  composition root in 35 files, 5,859 lines over the size limit in 32 files (largest: `expense_form_controller.dart`,
  `firebase_auth_repository_impl.dart`, `category_seed.dart`, `financial_data_sync_service.dart`).

**Decision (2026-12-10):** do not restore the script; split the 11 files by hand and keep relying on review.

**Re-check on the refreshed tree** (grep, not the old script, so counts differ in method): no `domain`/`data` file imports a
`presentation` layer; `cc_micro_features` imports no app module; `domain_features` imports no `data_config`; no `print(` or
`developer.log(` and no hard-coded `Colors.*` in production code. No hand-written file under `lib/` is over 300 lines
except three data tables. **Legacy still present:** 73 `getIt<` calls in 42 files outside the composition root and 69 `Get.find<…Controller>`
calls in 46 non-page files (bridge impls excluded). They are now frozen by `scripts/check_boundaries.dart` (see section 5):
a file that gains one fails CI.

### F7 — BRD contradicts itself on deleting an investment position · Medium

> **BRD corrected** to the §9 behaviour (reconciled legs kept, open ones removed).

- §6 *Investment Tracking*: deleting a position "is **refused** once any of its transactions is reconciled".
- §9 *Functions*: reconciled transactions are **kept**, open ones soft-deleted.
- Code (`WalletLedger.removeTransactionsOf`, `wallet_ledger.dart:126`) does §9: the delete always succeeds,
  reconciled legs survive on the liquid wallet, open *Thu vào* legs are removed. So a position can disappear while
  part of its history stays. Fix the §6 sentence, and consider whether a partial delete is what you want.

### F8 — No 500,000,000 cap · Medium

> **BRD corrected** to the real limits.

BRD §6 *Smart Entry Safety*: "amounts above 500,000,000 are rejected". Actual limits
(`core/quick_entry/quick_entry_alias_dataset.dart`): receipt line items ≤ 10,000,000; local text parsing < 100
billion (deliberately, for mortgages); the Gemini response parser (`smart_entry_response_parser.dart`) has **no**
upper bound. Phone and invoice numbers are stripped as described. Update the BRD to the real limits, or add a cap to
the AI path.

### F9 — Guest prompts fire earlier than documented · Medium

> **BRD corrected** to 6 / 13 records; the code is unchanged (the two seeded wallets still count).

`GuestLoginPromptService.countFinancialRecords` counts wallets with `box.length`, which includes the two wallets
seeded on first launch (`wallet_local_datasource.dart:42-52`). Seeded categories are excluded, seeded wallets are not.
A guest therefore sees the first prompt after **6** records of their own and the final warning after **13**. Archived
budgets also count (F2). Fix: exclude `wallet_cash` / `wallet_bank` like `CategorySeed`.

### F10 — Sync and read cost grows with history · Medium

> **Fixed (pull side).** `FirestoreSyncService.fetchChanges` queries `syncedAt > cursor - 5 min` (server time) per
> collection; `SyncCursorStore` keeps cursors in SharedPreferences, clears them on cache wipe, and forces a full
> pull when none exists, after a failed incremental query and every 7 days. Tombstones now carry `syncedAt` and use
> the same path. Cursors move only after a successful merge. Tests: `sync_cursor_store_test.dart`. **Still open:**
> the repositories' read-the-whole-box cost (`TransactionRepository`), left out of scope as agreed. **Update (2026-12-10):** wallet,
> liability, budget, period and type queries now filter the stored records before turning them into entities and sorting,
> so they pay for their own rows; a full read (`getListTransactions`) and the sort of what matches still touch every match.
> Hive keeps the box in memory, so this is an allocation and CPU cost, not disk. A cache was considered and rejected: a
> stale read in a finance app costs more than the saved work, and it cannot be verified without running the app. Documents
> written before `syncedAt` existed are only picked up by the weekly full pull. Not verified against live
> Firestore: the range query on `syncedAt` needs no composite index, but confirm on a real account.

- Each pull (`_runPull`) fetches **every** document of six collections — on sign-in, on reconnect and on the Budget
  Allocation pull-to-refresh. Firestore read billing and time grow linearly with the user's whole history. Use a
  `lastModifiedAt > lastPull` query.
- Conflict resolution compares client clocks (`lastModifiedAt` strings); a device with a wrong clock wins or loses
  edits incorrectly.
- Every `TransactionRepositoryImpl` query loads, maps and sorts the whole Hive box (`_allSortedDesc`); runway, level,
  budget policy and reports each do so. Fine today, slow after years of entries.

### F11 — Rules enforced only in the UI · Medium

> **Fixed.** `DeleteWalletUseCase` (+ `WalletDeletionRule`, `WalletDeleteOutcome` now in `wallet/domain`) holds the
> protected / not-empty / investment rules; `WalletController` only calls it (it now has 6 constructor
> dependencies, one over the AGENTS.md limit). Tests: `delete_wallet_usecase_test.dart`.
>
> **Transaction window: resolved the other way.** The product owner confirmed there is **no** 30-day limit: an
> entry can be edited or deleted for as long as it is not reconciled; the Report tab only decides which entries are
> listed. The 30-day check was removed from `UpdateTransactionUseCase`, the Report's `hasEditableTransaction` and
> the constant `transactionEditWindowDays`; the unused `transaction.validation.edit_window` key was removed from
> all 5 locales. `reconciled_period_lock_test.dart` now checks that a 400-day-old unreconciled entry can be
> deleted.

- Wallet delete rules ("not empty", "protected") live in `WalletController` (`wallet_controller.dart:343-345`), not
  in a use case.
- ~~The 30-day window is checked in `UpdateTransactionUseCase` but not in `DeleteTransactionUseCase`.~~ Not a
  defect: the BRD's 30-day edit window was itself wrong (see the note above).

Move both into the domain layer, as `BudgetLimitEditPolicy` already does for budgets.

### F12 — Smaller items · Low

> **Update (2026-12-10):** the demo routes and their `examples` and `comment` features are removed; ko, ja and zh now have all
> 814 keys (name suggestions translated; the bank and e-wallet brand lists are kept as in English). **Kept on purpose:**
> `phone_numbers_parser` stays in `quick_entry_text_cleaner.dart` (the `cc_sdk_phone` wrapper validates international
> numbers; this code parses Vietnamese local numbers with a caller country, which it does not offer), the per-wallet
> currency conversion in `WalletLedger._bookBalance` (older records may still carry another currency; removing it would
> change their balances), and the translated labels stored in reconciliation adjustments (changing them needs a data
> migration and a new display path). The investment and liability trend use cases are still untested.
>
> **Fixed earlier:** runway days roll into months (no more "30 days"), the unused category fetch (which could fail the
> runway) is gone, README no longer says the BRD is git-ignored; runway tests added. **Still open:** translated
> labels stored in reconciliation records, ko/ja/zh missing keys, leftover multi-currency paths, demo routes,
> `phone_numbers_parser` import, tests for level / trend / budget-insight use cases.

- **Runway can say "X months and 30 days"**: `days = round(fraction × 30)` (`get_financial_runway_usecase.dart:142`)
  reaches 30 for fractions ≥ 0.983. Roll it into the next month. The category fetch in the same use case is unused.
- **Translated text stored in data**: reconciliation adjustments store `el.tr(...)` labels in the record
  (`perform_reconciliation_usecase.dart`), so their category/note stay in the language active at that moment, and the
  domain layer depends on localization.
- **Translations**: ko, ja and zh lack 13 keys (name suggestions, `nav_reconcile`, …) and fall back to English.
- **Leftover multi-currency paths** after the one-book-currency change: per-wallet currency conversion in
  `WalletLedger._bookBalance` and the "wallets can hold different currencies" comment in
  `PerformReconciliationUseCase`.
- **Demo code in production**: `CommentRoute`, `CommentDetailRoute`, `SimpleCubitRoute`, `AdvanceBlocRoute` are
  registered in `lib/core/navigation/config/auto_route/app_router.dart`; `biometric` and `messaging` micro-features
  are not used by the app.
- **Vendor package outside its ring**: `domain_features` imports `phone_numbers_parser` directly
  (`quick_entry_text_cleaner.dart:2`, moved there by the F6 split) although `cc_sdk_phone` wraps it.
- **Doc drift**: `README.md` says the BRD is git-ignored, but it is tracked on `qltc` (the `.gitignore` line is
  commented out).
- **Test gaps:** closed for the level, trend, budget-insights and anomalies use cases (`get_user_level_status_usecase_test`,
  `get_trend_data_usecase_test`, `budget_anomalies_and_insights_test`, 33 cases); runway was covered earlier. The chart use
  cases for investment and liability trends still have none.

## 5. What is left

1. **Before the next store release:** F5 (real ebook URL; `emergencyFundEbookUrl` in `emergency_fund_constants.dart:5` is still
   `https://example.com/terms-of-service`); ship a build without the Slack webhooks (the webhooks
   themselves stay); confirm on a real account that the incremental pull works (the `syncedAt` range query).
2. **Guardrails:** done: the missing tests were added and a boundary guard runs in CI (item 7). Still untested: the investment
   and liability trend use cases.
3. **Scale:** the repositories' read-the-whole-box cost (F10, second half).
4. **Cleanup:** the rest of F12 (stored translated labels, ko/ja/zh keys, leftover multi-currency paths, demo routes,
   `phone_numbers_parser` import).
5. **Operations:** set a container-image cleanup policy for `relaySlack` (`firebase functions:artifacts:setpolicy`).
6. **Constructor size (limit 5, AGENTS.md IV.3): done.** Eight classes were brought down: `FinancialDataSyncService` 9 to 5
   (new `CloudPushRunner`, `CloudPullRunner`), `AddLiabilitySheetController` 8 to 5 (`AddLiabilityWriter`),
   `LoginBloc` 7 to 5 (`SocialSignIn`), and `ReportController`, `CategorySettingsController`,
   `BudgetAllocationController`, `ReportDataLoader` and `GenerateAiFinancialAdviceUseCase` 6 to 5. A scan of every
   injectable class in the app finds none above 5; there is no automatic check for this one.
7. **Boundary guard: done.** `scripts/check_boundaries.dart` (melos `check:boundaries`, CI step "Boundary guard") is a per-file
   ratchet over `git grep`: it fails when a file gains a `getIt` call outside the composition root or a
   `Get.find<…Controller>` outside pages, against `scripts/boundary_baseline.txt`. It does not restore the old import
   checker. The baseline was already paid down once (133 to 79 `getIt` calls: the transaction and budget-allocation widgets read providers from their controller or page, the expense and income forms take `TransactionSaver` and `TransactionSuggestionSources`, the liability forms now take their collaborators through `LiabilityFormServices`, `ExpenseSuggestionSources` replaced 8 in a mixin, and `TransactionController` now receives `GuidelineProvider`). Next: keep paying it down (`dart scripts/check_boundaries.dart --update` after removing uses).
