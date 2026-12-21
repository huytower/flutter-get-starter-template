# Context for continuing this conversation in Codex Cloud

The user requests cloud/background execution and remote commands from their phone through Dot. This file transfers the actionable checkpoint. It is a summary of the conversation and approved decisions. A cloud task still needs to be created and its running workspace verified.

## Repositories and execution scope

- App: https://github.com/huytower/flutter-get-starter-template, branch `qltc`. Local HEAD observed during handoff preparation was `54c0d0ad`, subject `done/OWAPS`.
- SDK: https://github.com/huytower/cc_core_sdk, branch `main`. Local HEAD observed was `c8511a6`, subject `done/OWAPS`.
- The local app and SDK working trees were clean at that observation. Confirm remote refs and the parent SDK pointer before continuing.
- A saved cloud environment named `flutter-get-starter-template` is ready and configured with both repositories. Its listed source revisions were older than the checkpoint above. A saved environment entry does not establish a running task or updated checkout.
- Read AGENTS.md and relevant package instructions, business requirements and skills. Keep SDK on main, report pointer mismatches, and preserve constructor injection and composition roots.
- Android/iOS OWASP is authorized. Flutter Web is deferred. Run analyze/tests. Native build/run/ADB requires the user's explicit request under AGENTS.md.
- Push to qltc triggers real distribution. Publishing a cloud development session does not itself authorize another application release.

## Decisions already approved

1. Preserve working business logic. Changes affecting existing flows need a reviewable impact plan. The updated plans for backup/file protection and Hive encryption/migration were approved.
2. Guest stays local. Recommend login for cloud data. Manual guest backup, recovery codes and export/import data features are outside scope.
3. Signed-in pending changes and pending cloud deletes wait for connectivity within the current session. Preserve existing datetime conflict resolution, paired financial operations and closed reconciliation protections.
4. Restore on another device by signing into the correct UID and loading server-confirmed data. Guest/pending local-only records depend on the original device until synced.
5. Exclude secrets, tokens, device keys, logs and reloadable caches from unintended OS backup. Native backup/transfer and lock-state acceptance remain to be verified.
6. Encrypt seven sensitive Hive boxes, including application owner/profile/pending metadata. Preserve guest and pending data through upgrade. Keep originals authoritative before the group commit marker and finish forward after commit. Errors retain data and block unsafe opening.
7. Previously approved logout/session cleanup discards local A data, cancels/invalidates A operations and isolates B. Follow the current accounts-privacy.md for the approved Firestore SDK cache lifecycle. Writes already acknowledged by the server remain in A's cloud account.
8. Phase 5 dependency injection direction was approved. Keep DI/bootstrap and controlled page/route/binding controller creation as composition roots.
9. This conversation was assigned independent review and verification when the user confirmed another local session was implementing. Confirm that implementation ownership before starting concurrent edits.

## Owning documents

- docs/OWASP_MOBILE_COMPATIBILITY_PLAN.md
- docs/OWASP_MOBILE_REMEDIATION.md
- docs/OWASP_INDEPENDENT_VERIFICATION.md
- docs/PHASE_5_IMPLEMENTATION_PLAN.md
- docs/BUSINESS_REQUIREMENT.md
- docs/business_requirements/application-security.md
- docs/business_requirements/accounts-privacy.md
- docs/business_requirements/app-architecture.md
- shared/cc_core_sdk/integrate_OWASP.md

## Verification checkpoint

The independent review directly ran 14 app_config migration/recovery tests, four App Shell migration/bootstrap/transport tests, 26 Firestore and paired-transaction tests and seven WebView/legal navigation policy tests. All 51 passed. app_config analyze passed. Root analysis at that earlier working-tree checkpoint reported ambiguous imports in modules/bridge/test/di_registration_test.dart and a const diagnostic in test/core/startup_di_test.dart. The implementation session subsequently committed newer source. Recheck these diagnostics against the chosen revision before treating them as current defects.

Key outstanding boundaries include the Slack relay/release delivery path, server-enforced reconciliation business authorization, native secure storage and locked-device behavior, actual kill/disk-failure recovery, large-ledger startup time, signed artifacts and staging compatibility. Candidate rules and local tests alone do not establish deployed production behavior.

The user requests a final OWASP verification by numbered plan item, explaining the relevant security category, cause, source/test evidence, sample diagrams and severity/change-impact scores. The independent verification document provides the current structure and findings to revalidate.

## First cloud actions

Verify the running workspace contains the intended app revision and SDK revision, including the correct submodule layout. Read the owning documents and fresh git status. Verify Flutter/toolchain readiness. Re-run the relevant analyzer and regression checks on that revision. Preserve existing cloud setup, secrets and local edits. Report the actual cloud task link and source revisions after creation, so the user can identify and command the intended task from their phone.
