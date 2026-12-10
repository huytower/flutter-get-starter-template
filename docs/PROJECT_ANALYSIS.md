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
| D1 | `getIt` and `Get.find` legacy calls frozen by the guard | Low | Architecture debt |
| T1 | Two trend use cases have no tests | Low | Test gap |
| O1 | Verify the incremental pull on a real account | Medium | Verification |
| O2 | Container-image cleanup policy for `relaySlack` | Low | Operation |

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

Also left: `BudgetLimitRepositoryImpl.deleteBudget` (hard delete) has no caller since delete became archive; and
archived budgets plus the two seeded wallets count as "records" for the guest prompts (the BRD documents 6 / 13).

### D1 — `getIt` and `Get.find` legacy calls · Low

`scripts/boundary_baseline.txt` records the exact numbers: 78 `getIt` calls in 45 files and 69
`Get.find<…Controller>` calls in 46 files. The guard fails a file that gains one, so this cannot grow unnoticed.
The rule and its soft spot (display-only widgets) are in `AGENTS.md` IV.2.

Where the debt really is, in order of value:

1. **Controllers, services and mixins** that call `getIt`: strict by the rule; fix by constructor injection or a small
   injected class (see the `TransactionSaver` / `LiabilityFormServices` pattern). `TransactionController` still has
   5 (lazy registration of form controllers), `report/quick_edit_transaction_sheet_controller` 5.
2. **`Get.find` between features** (69): route through a `*Provider` plus a bridge impl, one provider per need.
3. **Widgets below the page**: only where the widget has logic or a test.

### T1 — Test gap · Low

The investment and liability trend use cases have no tests (the level, trend, budget-insight, anomaly and runway use
cases do).

### O1 — Verify the incremental pull · Medium

Confirm on a real account that the `syncedAt` range query works and needs no composite index.

### O2 — Container-image cleanup policy · Low

`relaySlack` deployed with a warning that no cleanup policy exists. Set one with
`firebase functions:artifacts:setpolicy`.

## 3. Not verified at all

The app was never built or run for this analysis. Not exercised: live Firestore sync, Apple/Google sign-in, account
deletion, quick entry, report AI advice, and the refactored screens. CI status of this branch is unknown (no `gh`
available in the analysis environment).
