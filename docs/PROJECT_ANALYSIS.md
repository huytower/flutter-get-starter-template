# Project Analysis — what is still open (code vs. `BUSINESS_REQUIREMENT.md`)

> **Snapshot:** branch `claude/project-analysis-b4687e` (2026-12-11), SDK submodule `cc_core_sdk` @ `e51a167`.
> This file lists only what is **not** fixed yet. Everything that was fixed or settled lives where it belongs, so
> nothing is repeated here:
>
> - rules and conventions → `AGENTS.md`
> - product behaviour → `BUSINESS_REQUIREMENT.md` (corrected to match the code where the code was right)
> - release, CI and the Slack relay → `CICD_SETUP.md`
> - history of each fix → `git log`
>
> **Method and limits:** every claim below was checked in the code (file given). Nothing was built or run on a
> device, and nothing was checked against live Firestore, so each "verify" item below is a real to-do.

## 1. Open items

| # | Item | Severity | Kind |
|---|---|---|---|
| F5 | Emergency Fund ebook link is a placeholder | **High** | Release blocker |
| F4 | Ship an app build without Slack webhooks | Medium | Operation (yours) |
| F10 | Sync clock trust, and repository reads that still touch every match | Medium | Design debt |
| F12 | Four small leftovers, kept on purpose | Low | Cleanup |
| D1 | Strict-layer `getIt` (15 files) and `Get.find` (14 files) in controllers, mixins and core classes | Low | Architecture debt |
| O1 | Verify the incremental pull on a real account | Medium | Verification |

## 2. Details

### F5 — Emergency Fund ebook is a placeholder · High

`core/constant/emergency_fund_constants.dart:5` → `https://example.com/terms-of-service`. Opening it satisfies the
"ebook viewed" unlock condition, so the unlock works but points users at a page that is not the ebook. The BRD's
release-blocker list already names it. Needs the real URL from the product owner.

### F4 — Build without webhooks · Medium (operation)

The app no longer holds a webhook: posting goes through the `relaySlack` Cloud Function (deployed, both secrets set;
see `CICD_SETUP.md`). What is left is to **release a build that contains no webhook**; until then the published alpha
and TestFlight builds still carry the old URLs.

**Decision (2026-12-10):** the `#crash` and `#user_feedback` webhooks are kept, not revoked. The accepted risk is that
anyone who extracts a URL from an old build can post to those two channels. If that is ever abused, rotate the
webhook in Slack and update the two function secrets. The URLs were also pasted into a chat once; rotate them if that
chat is not private.

### F10 — Sync and read cost · Medium

The pull is incremental (`syncedAt` range query with a cursor, a full pull every 7 days). Still open:

- **Client clocks decide conflicts.** Conflict resolution compares `lastModifiedAt` strings written by the device, so
  a device with a wrong clock wins or loses edits wrongly. Fix needs a server timestamp on write.
- **Repository reads.** Wallet, liability, budget, period and type queries now filter stored records before mapping
  and sorting, but a full read and the sort of what matches still touch every match. Hive keeps the box in memory,
  so this is allocation and CPU, not disk; it matters after years of entries. A cache was considered and rejected
  (a stale read in a finance app costs more than the work saved, and it cannot be verified without running the app).
- **Documents written before `syncedAt` existed** are only picked up by the weekly full pull.

### F12 — Leftovers kept on purpose · Low

Each was looked at and left alone; do not "fix" without the stated change.

| Item | Where | Why it stays | To remove it |
|---|---|---|---|
| `phone_numbers_parser` imported directly | `quick_entry_text_cleaner.dart:2` | `cc_sdk_phone` validates international numbers; this parses Vietnamese local numbers with a caller country, which the wrapper does not offer | Add that capability to `CcPhoneNumberValidator` in the SDK (a submodule PR), then use it |
| Per-wallet currency conversion | `WalletLedger._bookBalance`, comment in `PerformReconciliationUseCase` | Older records may carry another currency; removing the path changes their balances | Migrate old records to the book currency first |
| Translated labels stored in reconciliation adjustments | `perform_reconciliation_usecase.dart` (`el.tr`) | Fixing it changes the stored data and needs a display path for old records | Store a key and translate at display time, with a migration |
| `biometric` and `messaging` micro-features unused by the app | `shared/cc_micro_features` | Reusable verticals for other apps | Remove only if no other app will use them |

Also left: archived budgets and the two seeded wallets count as "records" for the guest prompts (the BRD documents 6 / 13).

### D1 — Strict-layer `getIt` / `Get.find` · Low

`AGENTS.md` IV.2 is strict for `domain/`, `data/`, controllers, services and mixins, and soft for widgets below the
page (both `getIt` and `Get.find` of another feature's controller), so only the strict layers count as debt. Widgets,
bottom sheets that build their own controller, the shell (`lib/`) and the bridge orchestrators are not listed. The CI
guard still stops any file from gaining one (`scripts/boundary_baseline.txt` has the exact numbers).

All paths below are under `modules/domain_features/lib/`.

- **`getIt`, 15 files, 31 calls:** `features/transaction/presentation/get_x/` `transaction_controller` (5),
  `expense_saved_notice` (3), `expense_form_controller`, `investment_submit`, `suggestion_prefill_mixin`,
  `transaction_form_controller` (1 each); `features/report/presentation/get_x/quick_edit_transaction_sheet_controller`
  (5); `features/budget_limit/presentation/get_x/` `add_budget_limit_sheet_controller` (3), `budget_limit_controller`
  (1); `features/guideline/guideline_controller` (2); `features/reconciliation/presentation/get_x/reconciliation_controller`
  (2); `features/budget_allocation/presentation/get_x/budget_allocation_controller` (1);
  `features/liability/presentation/get_x/liability_list_controller` (1); `core/get_x/prj_get_controller` (1) and
  `core/get_x/prj_get_view` (1; a view helper that registers a controller, so possibly an entry point, decide before
  changing).
- **`Get.find<…Controller>`, 14 files, 26 calls:** `features/liability/presentation/get_x/` `liability_list_controller`
  (4), `add_liability_writer` (3), `borrow_form_controller`, `lend_form_controller` (1 each);
  `features/reconciliation/` `get_x/reconciliation_controller` (4), `actions/reconciliation_entry_guard` (1);
  `features/transaction/presentation/get_x/` `transaction_form_controller` (3), `expense_form_controller` (2),
  `investment_form_controller` (2), `expense_category_selection`, `investment_submit`, `quick_entry_intent_router`,
  `transaction_controller` (1 each); `features/budget_limit/presentation/get_x/budget_limit_controller` (1).

Fix each by constructor injection or a small injected class; for `Get.find`, a `*Provider` plus a bridge impl.

### O1 — Verify the incremental pull · Medium

The query is one range filter on `syncedAt` per collection (`firestore_sync_service.dart:157`), so Firestore needs no
composite index. Still to confirm on a real account (this cannot be done from the code): that a second device receives
an edit, a delete (tombstone) and a record written before `syncedAt` existed (only the weekly full pull picks that up).

## 3. Not verified at all

The app was never built or run for this analysis. Not exercised: live Firestore sync, Apple/Google sign-in, account
deletion, quick entry, report AI advice, and the refactored screens. CI status of this branch is unknown (no `gh`
available in the analysis environment).
