# OWASP mobile — remediation after the 21 December review

The user authorized proceeding with the reviewed local fixes. This file records their impact and verification scope. It does not authorize a push, distribution, Firestore rules deployment, or a new backend contract.

## Server business authorization follow-up
### Safe cutover rule

`ENABLE_FINANCIAL_COMMANDS` is compile-time (`bool.fromEnvironment`), not a Remote Config kill switch. Deploy and test backend/Rules first, ship the new code with the flag false, complete migration and staging checks, then produce a reviewed artifact with the flag true. If activation fails, stop financial writes and retain pending commands; do not reopen direct owner writes as rollback.


The user approved D1–D5 on 21 December 2026 for local/emulator implementation and verification. It covers server-enforced reconciliation locks, linked writes, offline rejection handling and client compatibility. The command backend and Flutter outbox were verified in a local checkpoint, but the current app still selects legacy sync by default because `ENABLE_FINANCIAL_COMMANDS=false`. In plain terms: the new path is not being used by real users yet. [Verification evidence](FIRESTORE_BUSINESS_AUTHORIZATION_VERIFICATION.md) separates recorded test results from remaining product/staging integration. This does not establish production enforcement. Infrastructure deployment, real-data migration, Rules/API deployment and release pushes remain outside this approval.

## Scope and user impact

- Preserve the user's import fix and the shared GetIt instance. Re-run bootstrap and environment tests.
- Repair encryption upgrades before normal Hive readers or synchronization start. Use the installed Hive CE adapters to copy detached records and compare their complete persisted representation; never use display strings as evidence of equality. Preserve original boxes until every encrypted replacement is validated. Fail closed on malformed state, missing keys, or unreadable replacements. Do not erase or silently reset a ledger.
- Exclude device-bound local stores, session caches, keys and diagnostic files from OS backup on both Android backup formats and iOS. Guest and unsynced data remain local; cloud restores only server-confirmed data for the signed-in UID. Export/import and guest recovery on another device remain out of scope under the approved policy.
- Keep bundled legal pages and their language JavaScript working. Allow explicitly approved bundled sibling documents and fragment links. Block network/custom-scheme navigation within this privileged local WebView; do not execute the language script in external content.
- The earlier hold on Slack transport was superseded by the user's relay migration approval on 21 December. Local reporters now use the inspected callable contract; direct webhook transport and build inputs were removed. See [Slack relay migration](SLACK_RELAY_MIGRATION.md) for evidence and remaining device/release checks.

## Verification

Use real generated Hive adapters, including application ownership/pending deletes and wallet records. Cover pre-commit retry, partially completed swaps, restart after new writes, wrong/missing keys, malformed state and failed comparison. Verify source files remain intact on failure. Re-run affected package analyzers, App Shell bootstrap/transport tests and WebView policy tests. Record native signing, restore, locked-device, permission and staging checks as pending until observed on Android/iOS. All emulator tests must use a local demo project.

## Observed results

- Root, app_config and cc_micro_features analyzers: clean.
- Complete App Shell suite: 42 passed after the startup DI follow-up, including both real-model seven-box fixtures and existing theme behavior.
- Complete app_config suite: 20 passed, including 14 migration/recovery checks.
- Firestore client synchronization: 23 passed.
- Financial failure, transaction batch, account-settings race and wallet regressions: 10 passed.
- Generic and bundled-document navigation policies: 7 passed.
- Android backup XML parsing/path checks and parent/SDK diff whitespace checks: passed.
- No layout or user-facing localization changes. A subsequent device launch exposed a stale pre-existing bridge DI module: the annotated AccountCleanupProviderImpl was absent from its generated registrations. The startup follow-up regenerated the bridge package before the App Shell and added actual generated-graph resolution tests. All 42 App Shell tests and 9 bridge tests passed; the regression resolves the real cleanup binding and startup RoutingStrategy with platform boundaries replaced by fakes. The earlier compilation-only checks did not cover that runtime lookup.
- Existing Assistant test harnesses emit missing-localization-key warnings; their assertions pass.

## Manual acceptance before distribution

1. Upgrade a disposable Android/iOS test installation containing a guest ledger and a signed-in ledger with pending changes. Check balances, owner, transfers/investment pairs, reconciliation data and pending deletes before/after; restart and record another entry. Never use the only copy of a real ledger for failure injection.
2. Kill before/after the marker and during swaps; test low disk and unavailable secure storage. Check that failures retain the authoritative files. Verify cold start and background resume after reboot/first unlock/lock, and time startup with a large ledger.
3. Verify logout A/login B online and offline with the real Firestore native client. On another device sign into the same UID and recover only server-confirmed data. Check OS backup/transfer does not restore local stores without their device key.
4. Open Terms and Privacy, change language, follow the bundled sibling link and return. Confirm network/custom-scheme links stay outside the local JavaScript WebView policy; check the real ebook separately.
5. Verify the new merged manifest, permissions, HTTPS flows, signing certificate and iOS entitlements on the actual distribution revision. Run rules/client compatibility on staging and clean-checkout CI on supported runners.
6. Verify guest/signed-in feedback and controlled crashes on Android/iOS through relaySlack with real App Check. The local migration and GitHub secret cleanup are complete; new artifact inspection and mobile end-to-end delivery remain pending. No rules deployment, application release or branch push was performed.

The record codec is confined to app_config and uses the pinned Hive CE binary reader/writer implementation because Hive CE has no public detached-record serialization API. Registered generated adapters remain the source of truth. Upgrading Hive CE requires these compatibility tests before release.
