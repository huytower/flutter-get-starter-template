# Implementation checkpoint

The user approved phases 1–3 and then phases 4, 6 and 7 of the financial integrity review. They approved the phase 5 implementation plan separately. Existing work remains uncommitted on `qltc`, based on `80abc9bd`, with SDK edits on `main` at `1d4ae99`. No push or release was requested or performed. Do not discard these edits.

## Financial integrity work

- Session epochs invalidate old pulls and uploads. Sync pauses immediately during an account change. Explicit logout is allowed offline and while sync is pending. Local unsynced records are intentionally discarded, while cloud account data remains.
- All six financial Hive boxes are cleared and compacted. Account settings, selections, mounted form drafts, report state and cached advice are cleared. Late settings merges preserve newer local edits and reject old account responses.
- Mutation paths propagate reconciliation-read failures. Investment pair lookup failures stop edits and deletes. Wallet deletion removes open transactions and preserves reconciled transactions.
- Related transactions use one local batch with rollback and one Firestore transaction for a two-leg group. Old session epochs are checked before write-back and inside cloud transaction callbacks.
- Missing exchange rates stop transaction writes and currency selection. Cached rates can be used offline. First launch offline keeps USD and defers GPS, including the Expense form location path. Delayed initial detection cannot replace another account's chosen currency.
- JSON translations and runtime maps are synchronized. `scripts/generate_translations.mjs` maintains keys and compatibility aliases. SDK orientation retries after platform failure.

## Dependency injection and composition

The approved plan is `docs/PHASE_5_IMPLEMENTATION_PLAN.md`. Currency selection receives its controller through constructors, without resolving dependencies in widget build. Profile device settings have a dedicated injected action class. Report queries and advice have dedicated injected classes, leaving five ReportController dependencies. Broader Transaction, Quick Edit and cross-feature controller migrations are still pending.

Large files in the affected flows were split into library parts while retaining public controller methods. This includes financial sync, Expense, Income, Investment, Profile, Report, currency selection and common transaction form keyboard logic. This does not establish that every historical architecture violation has been removed.

## Verification at this checkpoint

`melos run gen` completed. A complete `melos run test` passed before the final draft cleanup additions. Later full domain tests passed with 877 cases and one configured store screenshot skip. Bridge then passed seven tests and App Shell passed 38 tests after the required form-controller exports were added. Message passed ten tests after translation regeneration. SDK passed 51 tests. Additional account handoff and delayed currency detection tests passed.

A final full domain run and root analyzer were started by exec session 93263. Logs are `%TEMP%/phase-last-domain-tests.txt`, `%TEMP%/phase-last-analysis.txt` and `%TEMP%/phase-last-fix.txt`. Read their completed results before claiming final verification. Other useful logs include `phase-workspace-final-tests.txt`, `phase-bridge-fixed-tests.txt`, `phase-shell-fixed-tests.txt`, `phase-translations-final.txt`, `phase-form-reset-tests.txt`, `phase-handoff-tests.txt` and `phase-currency-owner-tests.txt`.

No Flutter build, app run, ADB or native device verification has been performed. Follow repository instructions for manual device verification.

## Decisions still open

The Firestore SDK cache lifecycle decision is explicitly separate from the OWASP request. The user asked to retain the question because they do not yet understand the tradeoff. Neither immediate application-level isolation nor client/app recreation has been selected as the final cache policy. Do not force an app restart, delete cloud account data or present SDK persistence as already purged.

The Emergency Fund ebook still needs approved content or a real URL. Store privacy console declarations have not been independently verified.

## New authorized security work

The user authorized applying OWASP controls to Android and iOS without repeatedly requesting routine permission. Flutter Web is planned for later and must not be implemented in this batch. Use OWASP Mobile Top 10 2024 and MASVS for mobile verification, and OWASP Top 10 2025 for shared/backend risks and future web requirements. Keep guest/offline flows, provider sign-in, architecture and existing financial behavior intact. Do not publish builds automatically.

## Firestore cache decision approved

The user subsequently approved SDK persistence cleanup before B signs in. See accounts-privacy.md for the implemented flow and acceptance checks. Earlier statements about an unresolved decision describe the preceding checkpoint. Current security requirements and approved data policy are in [application security](business_requirements/application-security.md); current findings and acceptance gaps are in the [OWASP verification report](OWASP_INDEPENDENT_VERIFICATION.md). This checkpoint is historical.

Verification for SDK cache cleanup completed with 882 domain tests passing and one configured screenshot skip, eight bridge tests passing, and a final focused Profile/Firestore run with 138 tests passing. Package DI was regenerated. Root flutter analyze --no-pub reported no issues after the final source split. Native Android/iOS cache inspection and first post-cleanup read/write remain device acceptance checks. No distribution was triggered.
