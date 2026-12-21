# Financial command backend and emulator verification

This directory contains candidate Rules and the local implementation of the
approved [D1–D5 plan](../../docs/FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md).
No code in this change deploys a function, migrates a real account or publishes an app.

## Command protocol

The authenticated UID owns `users/{uid}/financialCommands/{operationId}`.
The client can create exactly one immutable document:

```json
{
  "request": {
    "schemaVersion": 1,
    "expectedRevision": 4,
    "operation": {
      "kind": "reconcile",
      "actualByWalletId": {"wallet_cash": 950000}
    }
  }
}
```

The Firestore trigger derives UID and operationId from the document path.
Rules validate ownership and the request envelope; the processor validates the
operation and every financial invariant. The Admin SDK is trusted infrastructure
and bypasses Rules, so its service account must have controlled IAM access.

The processor reads the request, account state and ledger under a Firestore
transaction. It writes all effects, the next shared revision and
`result: {status: "accepted", revision: 5}` atomically.
A business rejection writes only `result: {status: "rejected", code, revision}`.
Retrying the trigger returns the stored terminal result. Clients cannot change
the request, impersonate another UID or write their own result.

Supported operations: saveWallet, deleteWallet, saveTransactions,
deleteTransactions, saveLoan, deleteLoan, reconcile, undo, setAuditDay,
setCurrency, saveSettings, saveCategory, deleteCategory, saveBudget, deleteBudget.
A transaction group contains one single entry or exactly two linked legs.
The server generates reconciliation snapshots and adjustment records from
explicit actual counts, not client-supplied book totals.
Uncounted wallets are assumed to match server book balances at the cutoff;
future-dated transactions are excluded from that snapshot.

Every ledger operation contends on `financialState/ledger.revision`.
A rejected offline edit is not silently retried against a newer revision.
The first reconciliation permanently sets hasEverReconciled. Undo changes the
effective financial cutoff but never unlocks book currency. Display currency
selection remains a separate client integration requirement.

## Migration and rollout boundary

Without an administrator-installed `financialState/ledger`, the candidate Rules
retain the existing ownership-based legacy behavior. Once that document exists,
direct financial/settings/deletion writes are blocked, including old clients and
writes to the parent user document. Clients cannot install or delete this state.

An account is not automatically migrated. The emulator tests install a demo
baseline through the Admin SDK using initialState; that is a fixture, not a
production migration tool. Existing accounts require reviewed ID/timezone/date
normalization, pair and reconciliation consistency checks, known original
currency and an authoritative latest/previous reconciliation chain.
Unknown prior closes must not be inferred away just because current history is empty.

The Flutter integration is behind ENABLE_FINANCIAL_COMMANDS (default false).
The flag is a rollout control, never server authorization. Enabling it is
insufficient to migrate an account, and disabling it cannot reopen direct writes
after the account's server state exists.

Keep the flag off for real accounts until the following integrations are complete:

- User-facing rejection review/resolution, migration-review errors and pending
  reconciliation/undo status must be exercised through the app.
- Currency selection must submit a setCurrency command before the first close,
  and use display-only conversion afterward; the current legacy picker must not
  locally rebase a migrated book.
- Account-data deletion needs its authenticated server workflow; the existing
  direct delete-all client cannot erase a migrated ledger under these Rules.
- Loan creation/principal and large wallet/loan cascade workflows need app-level
  acceptance against the command boundaries. deleteLoan currently rejects
  records with active linked entries rather than leaving orphan transactions.
- Validate native SDK offline behavior, two-device acceptance, staging IAM and
  deployment region. The local source does not prove production enforcement.

No fallback opening owner writes is an acceptable post-cutover rollback.
Stop financial writes and retain the outbox if the new contract cannot run.

## Bounded operations

Requests are at most 64 KB. A successful command can emit at most 400 changed
documents and 700 KB of result data. The processor rejects oversized ledgers
before writes (10,000 records total, 5,000 per collection, 6 MB serialized).
These are deliberate failure bounds, not measured production capacity.
Bigger books require an approved indexed/aggregated ledger or freeze/recovery job;
do not split a reconciliation into independent partial commits.

The installed function target is Node 22. The current local emulator uses host
Node 24 and warns about that difference; exact deployed-runtime verification is
still required. No exchange-rate endpoint was used by the test fixtures;
currency conversion tests inject a rate, while production rate loading uses the
existing Frankfurter provider and validates freshness.

## Reproduce locally

Install the dependencies from the lockfile, and use only a demo project:

```powershell
npm.cmd ci --ignore-scripts
npm.cmd run test:unit
$env:RUN_FUNCTION_TRIGGER_TESTS = '1'
firebase.cmd emulators:exec --only firestore,functions --project demo-mobile-ownership "npm.cmd test"
```

The environment guards reject a nonlocal Firestore emulator. Without the explicit
trigger-test flag, that single test is skipped; acceptance requires it enabled.
The full run covers unit policy tests, Rules/transaction integration and a real
Functions emulator trigger. Expected PERMISSION_DENIED logs belong to negative
authorization tests.

Flutter tests live under modules/domain_features/test/features/firestore:
financial_command_outbox_test, financial_command_sync_test,
financial_command_projection_test and financial_write_batch_test.
They exercise persistent identities, temporary failures, terminal rejections,
session isolation, serialized push/pull, real Hive projection and explicit counts.
The command transport's native Android/iOS execution is not established by doubles.

These are prototype Security Rules: they isolate UID-owned data, preserve command
immutability and block direct ledger writes after a controlled migration.
Review and verify them before broad app distribution.
