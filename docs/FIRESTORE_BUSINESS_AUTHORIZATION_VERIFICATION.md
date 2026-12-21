# Command backend/outbox — implementation and verification

Observed on 21 December 2026. D1–D5 and the permanent book-currency lock were
approved. The user confirmed another session owns SDK/Firebase messaging work and
asked this work to continue on command backend/outbox without editing the SDK.

Status: **local backend/outbox milestone verified; production activation remains pending**.

### Trạng thái dễ hiểu
`ENABLE_FINANCIAL_COMMANDS` được đọc bằng `bool.fromEnvironment`, nên là cờ compile-time. Để bật phải build artifact mới với `--dart-define=ENABLE_FINANCIAL_COMMANDS=true`; không thể đổi an toàn behavior của bản app đã cài bằng Remote Config. Nếu backend chưa sẵn sàng mà build bật cờ, đó là cấu hình sai và commands không có đường xử lý hợp lệ.


- **Đã làm:** code command/outbox, Rules candidate và các kiểm thử local/emulator đã được
  chạy trong checkpoint này.
- **Chưa bật cho người dùng thật:** app vẫn dùng đường sync cũ vì
  `ENABLE_FINANCIAL_COMMANDS=false` (cờ mặc định). Cờ này chỉ là công tắc chọn đường
  code trong app, không phải quyền bảo mật và không thể thay thế Rules/API.
- **Chưa triển khai:** candidate Rules/Functions chưa được deploy lên Firebase production;
  chưa có tài khoản thật nào được migration; chưa có release build, push hoặc phân phối.
- **Ý nghĩa thực tế:** người dùng hiện tại không bị chuyển sang hợp đồng command mới.
  Muốn bật phải hoàn tất UI pending/rejection, migration dry-run, staging và được duyệt
  deployment riêng.

## Implemented behavior

- An immutable Firestore command mailbox, processed by a real Functions trigger.
  UID and operation ID come from the document path, protected by owner-only Rules.
- Server schema/amount/date/link validation and a shared account revision.
  Effects, revision and terminal result commit in one Firestore transaction.
  Trigger retries return the same stored result without another financial write.
- Closed-period create/edit/delete refusal, stored-original-date edit-window
  checks and complete transfer/investment pairs. Client timestamps never grant
  permission to overwrite a closed entry.
- Server-generated reconciliation snapshot and adjustments, one close per audit
  cycle/policy, current-cycle latest-only undo and a previous-record chain.
  The chain remains deterministic when two closes have identical timestamps.
- Permanent hasEverReconciled currency protection, including after undo.
  Before that lock, the server can convert a book using a validated provider rate.
  Currency conversion and display selection are not claimed as completed app UI.
- Candidate Rules block direct financial/settings/deletion writes for migrated
  accounts; legacy behavior remains until administrator-controlled migration.
  A client cannot install/remove that state or write a command result.
- A durable Flutter request identity and proposal, saved in the existing encrypted
  application box before transmission. Temporary failures keep it pending.
  A business rejection retains the proposal and requires explicit resolution.
- Stable-revision server pulls and Hive projection preserve edits made after a
  request was submitted. Terminal results persist before local acknowledgement.
  Queue ownership and session guards keep A's commands away from B.
- A shared local write batch delays upload during reconciliation, undo and wallet
  deletion. Explicit actual counts persist separately from untouched wallets.
  Initial-wallet acknowledgement ignores volatile upload-only timestamps, preventing
  repeated submission of an unchanged default wallet.
- Generated adapters/DI updated in app_config/domain_features. New command
  infrastructure is lazy and does not add a blocking startup network call.

## Results

| Check | Observed result |
|---|---|
| Complete Node policy + Rules/Firestore + real Functions trigger run | **29 passed, 0 failed, 0 skipped** |
| Scoped domain_features regression group below | **85 passed** |
| Real-Hive projection/capture rerun after adding close/reopen verification | **6 passed**; part of the 85-case group, not 6 additional distinct tests |
| Complete app_config suite | **20 passed** |
| Selected App Shell real-model migration and startup DI | **3 passed** |
| domain_features analyzer | **No issues found** |
| app_config analyzer | **No issues found** |
| app_config/domain_features code generation | Completed |
| Tracked diff whitespace check within the task scope | Passed |

The 29 Node tests comprise 20 policy tests and 9 Rules/Firestore/trigger tests.
The recorded Functions test submitted requests through the client SDK and waited for the
actual emulated trigger to produce its result; it did not bypass the trigger by calling
the processor directly. The JavaScript/Functions test source has since been removed from
this checkout during the requested cleanup.
Separate transaction tests intentionally invoke the processor twice or concurrently
to test duplicate delivery and revision races.

The Flutter command tests use doubles for network/state orchestration and real
Hive for projection/capture. They do not establish native Firestore plugin behavior
on Android/iOS. The expanded regression group emits an existing missing-localization
warning for wallet.emergency_fund_locked_hint; its assertions pass.

Two intermediate test runs failed while extending the new harness: a local helper
was referenced before declaration, then test cleanup removed Hive's built-in
DateTime adapter. Both were corrected. The final group passed; those failed runs
are not counted as acceptance.

Code generation initially failed because the concurrently added cloud_functions
dependency had not been resolved. Workspace bootstrap succeeded, then generation
completed. Generator dependency warnings remain distinct from analyzer errors;
the generated module was inspected to confirm FinancialWriteBatch registration
and injection into command sync, reconciliation, undo and WalletLedger.

## Verification evidence and retained tests

The 29 backend/emulator results below are the recorded checkpoint evidence from before
the repository-owned JavaScript/Node test and Functions files were removed during cleanup.
They are not a current production or deployment result, and the backend emulator suite is
not reproducible from this checkout unless those files are restored from the reviewed
checkpoint. Dart command/outbox source and Dart tests remain in the repository.

domain_features package:

```powershell
flutter test --no-pub test/features/firestore test/features/reconciliation test/features/wallet/wallet_flow_simulation_test.dart test/features/transaction/financial_failure_regression_test.dart test/features/profile/account_settings_race_test.dart
flutter analyze --no-pub
```

app_config package: flutter test --no-pub, then flutter analyze --no-pub.
App Shell: flutter test --no-pub test/hive_encryption_models_test.dart test/core/startup_di_test.dart.

## Important scenario evidence

| Scenario | Result exercised |
|---|---|
| Coffee 50,000 changed to 500,000 after close | Rejected; original amount remains |
| Write date equal to cutoff / back-dated create | Rejected |
| Stored original date older than the edit window | Rejected even when the proposed date is newer |
| One missing or inconsistent transfer/investment leg | Rejected without a partial ledger write |
| Repeated trigger delivery / lost client response | One revision/write; same operation identity reused |
| Two devices submit a close/edit at one revision | One commits, the other receives revision-conflict |
| Undo first close, then change book currency | Still rejected: permanent currency lock remains |
| Change audit day | Scheduling can reopen; old financial cutoff remains |
| ISO week/year near UTC versus account-local midnight | Uses the account calendar |
| Server response arrives after a newer local edit | New local content remains pending |
| Server rejects a proposal | Confirmed local values restored; proposal retained separately |
| Persisted reconciliation is closed/reopened in Hive | Explicit counts survive; untouched balances are not fabricated |
| Initial cash wallet has a volatile updatedAt | Acknowledgement succeeds instead of resubmitting forever |
| Logout/account change | Session/ownership guards prevent cross-account processing |

## Remaining work before activation

This milestone must not be presented as all D1–D5 product flows completed.
The [backend runbook](../security/firebase/README.md) records the activation gate:

1. Complete and verify user-facing pending/rejection/migration-review flows and
   explicit proposal resolution. The tested outbox API alone is not a finished UX.
2. Route the existing currency picker through setCurrency before the first close;
   implement display-only conversion after it. Do not let the legacy local rebaser
   operate on a migrated book.
3. Implement authenticated server account-data deletion before migrating accounts;
   the current direct client delete-all is blocked by the new candidate Rules.
4. Verify app-level loan creation/principal and cascade workflows against the
   command boundaries. Active-loan deletion currently refuses orphaning writes.
5. Run a reviewed migration dry-run, including local pending records, IDs,
   timestamps/timezone, linked legs and reconciliation chains. No production
   migration or automatic baseline acceptance exists in this batch.
6. Verify native offline/restart and two-device behavior, actual old app binaries,
   supported deployment runtime/IAM/region and capacity on staging.
   Local host Node is 24 while the configured function target is 22; exact runtime
   parity is not established. Currency tests inject rates and do not verify live FX.
7. Add the approved rollout flag to CI environment generation only at the intended
   release step. A missing flag stays false; a client flag never weakens server Rules.

Large books/operations fail explicitly at documented bounds rather than committing
partially. Production throughput and large-ledger startup cost have not been measured.
No SDK source was intentionally edited by this task; concurrent SDK changes are
preserved and not included in these verification claims.

## Owning implementation

- [Candidate Rules](../security/firebase/firestore.rules)
- [Flutter outbox](../modules/domain_features/lib/features/firestore/financial_command_outbox.dart)
- [Command orchestration](../modules/domain_features/lib/features/firestore/financial_command_sync.dart)
- [Confirmed-data projection](../modules/domain_features/lib/features/firestore/financial_command_projection.dart)
- [Backend runbook and bounds](../security/firebase/README.md)
