# Financial command backend — local candidate

Source checkpoint: 27 December 2026, app `72e55cae` + local CI/rollout preparation,
SDK `b063fbf3` on main. Deployment and real-account migration have not been performed.
`ENABLE_FINANCIAL_COMMANDS=false` remains the baseline.

[Approved contract](../../docs/FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md) ·
[Current verification](../../docs/OWASP_INDEPENDENT_VERIFICATION.md)

## Protocol and ownership

The Dart transport creates an immutable document at
`users/{uid}/financialCommands/{operationId}`:

```json
{"request":{"schemaVersion":1,"expectedRevision":0,"operation":{"kind":"setAuditDay","auditDay":2}}}
```

[Rules](firestore.rules) require the authenticated owner, an active migration
state and a valid envelope. Clients cannot change a request, result or financial
state. Once state exists, direct financial/settings/deletion writes are blocked,
including while deletion is in progress. Legacy accounts without state retain
their existing path.

[processFinancialCommand](functions/index.mjs) is now a document-created trigger.
The incompatible callable that wrote `{ok:true}` has been replaced.
[Processor](functions/command_processor.mjs) derives UID/operation ID from the
protected path, reads state and collections inside a Firestore transaction and
calls the [policy](functions/command_policy.mjs). Accepted effects, next revision
and terminal result commit together. Rejection records a code without ledger
effects. Redelivery returns the stored terminal result.

Terminal results are `{status:"accepted",revision:N}` or
`{status:"rejected",code,revision}`. No financial success is returned before effects.

## Financial policy

- Validate schemas, safe integer amounts, supported currencies, strict UTC dates,
  owned references and complete transfer/investment pairs.
- Reject closed-period creation, edits and deletes. Edit age uses the stored
  original date: 30 elapsed whole days is permitted; 31 is rejected.
- Derive reconciliation totals and adjustment slips on the server using the
  account's IANA time zone and weekly audit day. Keep a previous-cutoff chain.
  Only the latest reconciliation in its current policy/cycle can be undone.
- Audit-day changes increment policy version while retaining the prior cutoff.
  Undo never clears the permanent first-reconciliation currency lock.
- New loans include their initial disbursement in the same command transaction.
  Repayments cannot exceed issued principal. Wallet/loan deletion archives
  references and preserves closed history; complete open pairs are removed together.
- Before first close, setCurrency uses server-maintained exchange-rate documents.
  The scheduled refresh fetches complete supported quotes from the existing
  Frankfurter v2 HTTPS provider, validates them and saves rational rates.
  Fetch freshness is under 24 hours; publication age is at most seven days.
  Failed/stale rates reject the command without converting part of the book.
  Whole-unit rounding retains nonzero amounts and displayed wallet balances.
  No provider request or scheduler deployment was executed during local testing.

## Account deletion

`deleteFinancialAccountData` requires Firebase Auth, App Check, a sign-in within
four minutes and an expected UID equal to the verified UID. The expected UID is
a race guard, not authorization. It fences writes before recursive data cleanup.
A minimal `status:deleting` / timestamp marker permits retry if cleanup or native
Auth deletion is interrupted; it retains no ledger, balances or profile.
The Auth-delete trigger removes that marker after native Auth deletion.
Local tests exercise data cleanup, retry and the real emulated Auth-delete trigger.
Native reauthentication/cancellation remains a device acceptance item.

## Conservative transaction bounds

Request JSON: 64 KiB; ledger: 5,000 records / 4 MiB JSON; effects: 200 documents /
512 KiB JSON. Two additional writes store state/result. These are fail-closed
candidate bounds, not production throughput claims. Oversized cascades have
negative tests. Representative maximum-ledger load/timing and request-size
headroom still need measurement: synthetic local tests first, then a separately
approved production canary. No independent staging environment exists. No partial-write fallback exists.

## Reproduce local verification

Install the pinned packages with `npm.cmd ci`; use Java 21 and Firebase CLI.
The configured deployment engine is Node 22. All 31 tests passed again on
portable Node 22.24.0 on 27 December; the emulator confirmed node@22. The machine's
default Node 24 was left unchanged. CI pins Node 22.24.0 and Firebase CLI 15.22.0.

```powershell
npm.cmd run test:unit
firebase.cmd emulators:exec --only auth,firestore,functions --project demo-mobile-ownership "npm.cmd test"
node review_migration.mjs fixtures/empty_ledger.json
```

Only the demo project is used: Auth 127.0.0.1:9195, Firestore :8185,
Functions :5185. The fixture and migration reviewer are offline/read-only.
Unknown prior-undo evidence, malformed data, tombstones and historical
reconciliation chains stop for independent migration review; the tool never
invents a previous cutoff or writes migration state.

Rules are a tested prototype, not a production certification. Review IAM,
App Check enforcement, capacity, snapshot/restore and approved test-account
fixtures before separately authorized production cutover. The project has debug
local and production/release via CI/CD only; debug using Firebase sosachxin is
not isolated. Do not send synthetic destructive emulator tests to production. Do not reopen direct owner writes as rollback.
