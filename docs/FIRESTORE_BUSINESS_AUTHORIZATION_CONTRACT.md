# Financial authorization — approved contract checkpoint

Status: **D1–D5 approved; local/emulator milestone recorded; production activation pending** — 21 December 2026.
[Approved implementation plan](FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md).

This checkpoint records D1–D5 and the additional currency approval, with owning sources before changing the write path.
It does not authorize infrastructure deployment, real-data migration, rules/API deployment
or a release push.

## What “rollout disabled” means

The app's `ENABLE_FINANCIAL_COMMANDS` flag defaults to `false`, so the released/current
app continues using the legacy financial sync path. The new command path is present as
local code, but is not selected for real users by default. This flag is not server
authorization: after a future cutover, Rules and the server API must enforce access even
if a client is modified. No Firebase production Rules or Functions have been deployed,
no real account has been migrated, and no app release has been published for this
contract.

## Approval and current behavior
## Safe activation approach

`ENABLE_FINANCIAL_COMMANDS` is a **build-time feature flag**, not a remote kill switch. It is read from `--dart-define` and compiled into the app:

| Build | App behavior |
|---|---|
| `false` (default) | Use the existing direct-sync path. The new outbox/command path is not selected. |
| `true` | Use the command/outbox path with `operationId`, `expectedRevision` and server confirmation. |

The safe sequence is: deploy and verify API/Functions and Rules in staging; run a migration dry-run; release the new code with the flag still false; test pending/rejection, retry, two-device and old-client behavior; then migrate an approved cohort and build/ship with the flag true. The server must enforce UID, revision, closed-period and linked-write rules regardless of the client flag. Never enable the flag before the backend is ready, and never reopen direct financial writes as rollback.

If activation fails, stop financial writes and retain the outbox for resolution. Because this is compile-time, changing it requires a new reviewed artifact; Remote Config cannot safely switch an already installed app.


The user approved D1–D5 for local/emulator work: closed-period immutability,
rejecting new back-dated closed entries, current-cycle-only undo, revision-based
financial commands and a controlled removal of old clients' direct writes.

The reviewed checkpoint contained an immutable Firestore command mailbox, server processor,
revision-based policy, candidate Rules and a durable Flutter outbox with confirmed-data
projection. Legacy sync remains selected by default: `ENABLE_FINANCIAL_COMMANDS=false`.
No real account has been migrated and nothing was deployed; D1–D5 are approved targets,
not fully shipped production behavior.
See [implementation and test evidence](FIRESTORE_BUSINESS_AUTHORIZATION_VERIFICATION.md)
and the [backend runbook](../security/firebase/README.md).

## Source findings recorded before integration

| Source | Observed behavior | Contract consequence |
|---|---|---|
| transactions.md / UpdateTransactionUseCase | Updates use the original date; the current check rejects only when elapsed whole days exceed 30. Future dates remain possible. | Preserve the existing 30-day boundary using the server's stored original date and server time; test 30 days, just below 31, and 31 days. New dates must also pass the cutoff. |
| transactions.md / reconciliation.md | The former describes undo after a cycle has ended; the latter allows only the latest/current eligible cycle. | D3 selects current eligible cycle only. The approved target sections now distinguish this from current implementation. |
| access-levels.md / app-architecture.md | Signing in discards guest data and progress rather than importing it. | Keep discard behavior. The initial plan's guest-import wording was corrected; no import feature is authorized. |
| app-architecture.md, Localization | Changing book currency converts the entire book, with whole-unit rounding and a nonzero floor; converting back is lossy. | This modifies confirmed historical amounts and therefore intersects D1. The user has selected a permanent book-currency lock after the first reconciliation, with display-only conversion thereafter. |
| financial_sync_upload.dart | Deletes, wallets, transactions and reconciliations upload in separate stages. | Replace the financial operation boundary, rather than wrapping independent uploads and claiming atomicity. |
| firestore.rules | UID owner can write financial collections and delete profile documents. | Close alternate financial writes and protect entitlement deletion/recreation at cutover; preserve account deletion through the authorized backend workflow. |

Current source pointers:

- [UpdateTransactionUseCase](../modules/domain_features/lib/features/transaction/domain/usecases/update_transaction_usecase.dart)
- [UndoReconciliationUseCase](../modules/domain_features/lib/features/reconciliation/domain/usecases/undo_reconciliation_usecase.dart)
- [Upload](../modules/domain_features/lib/features/firestore/financial_sync_upload.dart)
- [Rules](../security/firebase/firestore.rules)
- [Transactions](business_requirements/transactions.md)
- [Reconciliation](business_requirements/reconciliation.md)
- [Architecture and currency](business_requirements/app-architecture.md)
- [Guest access](business_requirements/access-levels.md)

## Currency policy approved by the user

The user selected: **lock the book currency after the first reconciliation;
other currencies are display conversions only**.

- The server owns the original currency and a durable “ever reconciled” marker.
  Undoing the first/latest reconciliation cannot clear that marker or unlock currency.
- Before the first reconciliation, preserve the existing confirmed conversion workflow
  and supported exchange-rate/whole-unit rounding rules.
- After that point, display selection changes no stored transaction, opening balance,
  liability amount, budget amount, reconciliation allocation or snapshot.
- Entry forms continue to label and accept amounts in the book currency. Display choice
  must never be interpreted as an input-currency or persistence change.
- A missing/stale unusable rate must show unavailable conversion; do not relabel the
  original value with the selected display currency.
- Legacy accounts with reconciliation history require validated backfill of this lock.
  If records show an earlier reconciliation was undone, preserve the “ever reconciled”
  evidence where available; do not infer that an empty current history proves no prior close.

This resolves the currency-policy question. The implementation remains pending; no
exception allowing historical amount conversion is approved.

## Established command requirements

These requirements are independent of the currency choice:

- UID is derived from verified authentication, never a command payload.
- Every command has a stable operation ID, schema version and expected ledger revision.
  Idempotency belongs to UID + operation ID; a changed payload cannot reuse an ID.
- Every balance-affecting operation shares the same revision boundary, including changes
  to opening balances, wallet lifecycle, liability links, reconciliation and undo.
- The server checks schema, referenced ownership, stored original dates, all linked legs,
  current cutoff and tombstones. No arbitrary document patches or collection paths.
- Retry after an unknown commit result uses the original operation ID; rejected business
  commands do not retry automatically as a newly generated operation.
- The local confirmed ledger and pending/rejected proposal must remain distinguishable.
  Rejecting an edit restores confirmed balances without silently discarding the proposal.
- Account deletion is a separate authenticated/re-authenticated workflow and must remain
  possible. A period lock does not prevent the account owner from deleting their account.
- Non-financial client writes require explicit field allowlists; a writable profile field
  cannot change the effective cutoff, audit policy, book currency or paid entitlement.
- Current ISO date strings need explicit parsing/migration. Malformed dates must fail
  validation; neither server nor migration substitutes the current date.
- Atomic operation size limits need measured bounds. Oversized operations must fail
  before a partial commit or use a separately reviewed freeze/recovery process.

## Implementation and verification checkpoint

| Work | State |
|---|---|
| Record user approval and link it from OWASP/security requirements | Completed |
| Document approved target changes in transactions, reconciliation and architecture | Completed |
| Correct guest-import assumption using current requirements | Completed |
| Resolve currency policy | Completed: lock book after first reconciliation; display conversion only |
| Command schemas and fixtures | Implemented for the supported mailbox operations; see backend README |
| Backend, candidate Rules and Flutter outbox | Implemented locally behind a disabled rollout flag; complete product integration remains pending |
| Emulator tests, affected Flutter tests/analyzers and DI generation | Executed; see verification report for counts and limitations |
| Migration dry-run, staging and production cutover | Not performed; deployment approval remains separate |

The installed local tools include Node, Firebase CLI, Java and Flutter.
security/firebase contains the command processor and emulator tests, with no deployed API.
The user confirmed another session owns SDK/Firebase messaging changes. This work does
not edit SDK source or switch its branch. Shared pubspec/bootstrap changes were preserved.
