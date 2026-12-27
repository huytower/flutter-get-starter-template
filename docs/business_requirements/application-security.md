# Application security

Status is **Partial**. Security integration for Android and iOS was authorized on 20 December 2026. Flutter Web is **Planned** and is outside the current implementation batch.

## Documentation ownership

- [Current OWASP status and verification](../OWASP_INDEPENDENT_VERIFICATION.md)
  owns findings, test/analyzer results, the [phased implementation roadmap](../OWASP_INDEPENDENT_VERIFICATION.md#implementation-phases) and outstanding release gates. Current
  source is authoritative; a passing local test does not establish native or
  production acceptance.
- This topic owns stable security requirements and the approved data policy.
- [Signed native acceptance](../SIGNED_RELEASE_DATA_SAFETY_PLAN.md) owns the
  upgrade, key, backup, lock-state and performance matrix.
- [Slack relay](../SLACK_RELAY_MIGRATION.md) owns that integration's contract and
  delivery checks; [financial authorization](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md)
  owns approved server business targets and cutover gates.
- The [SDK guide](../../shared/cc_core_sdk/integrate_OWASP.md) owns reusable
  integration responsibilities rather than app-specific status.

## Approved local-data and recovery policy

Guest records stay local. Recommend login for cloud use; another device restores
only server-confirmed data for the authenticated UID. Pending records and deletes
remain in the active session until connectivity permits sync, preserving the
existing datetime conflict policy on the legacy path and financial invariants.
Migrated financial commands use the approved server revision/confirmation contract;
client timestamps cannot grant permission to overwrite closed history. Signing in alone
does not prove pending data has reached the server. If the original device is
lost or app data is erased before sync, local-only records are not recoverable
from cloud. Manual guest backup, recovery codes and export/import are outside scope.

Exclude device-bound stores/keys, secrets, tokens, diagnostic files and reloadable
session caches from unintended OS backup and device transfer. Preserve account
isolation and the approved logout/discard policy in accounts-privacy.md.

Encrypt the seven sensitive boxes: application, wallet, category, transaction,
budget, reconciliation and loan. Migration must run exclusively before normal
readers/writers, owner changes and synchronization. Do not add a network login or
per-open biometric requirement to the supported local flow.

Copy detached records through registered adapters, flush, reopen and compare
their complete persisted representation, including IDs, ownership, amounts,
currency, closed periods, linked legs and pending deletes. Before the group
commit marker, originals are authoritative. After commit, finish forward;
never restore an older plaintext snapshot over newly written records. Missing/
unavailable keys, malformed state or failed comparison must retain files and
block unsafe opening, without a silent empty-ledger fallback. Cleanup must
respect the active account, including migration files.

OS key/file unavailability must defer access and permit safe retry when available;
verify first unlock, locked-file reopen and resume separately. Downgrades after
migration require an app version that can read the new format. OS restore,
transfer, interruption, disk exhaustion and startup timing require explicit
native evidence before distribution.

## Approved server-authorization target

D1–D5 was approved for local/emulator implementation on 21 December 2026.
Server ownership, closed-period protection, revision and complete linked writes
remain acceptance requirements. A client build flag cannot replace enforcement.
The current implementation gap and activation blocker belong in the
[current report](../OWASP_INDEPENDENT_VERIFICATION.md); approved targets and
safe cutover remain in the [contract](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md).
Production deployment, real-data migration and release activation require their
own authorization and evidence.

## References

- [OWASP Mobile Top 10 2024](https://owasp.github.io/www-project-mobile-top-10/2023-risks/)
- [OWASP MASVS](https://mas.owasp.org/MASVS/)
- [OWASP Top 10 2025](https://top10.owasp.org/2025/)
- [Establishing a Modern Application Security Program](https://top10.owasp.org/2025/0x03_2025-Establishing_a_Modern_Application_Security_Program/)
- [Official Top 10 repository](https://github.com/OWASP/Top10)

Top 10 lists establish risk awareness. They do not by themselves demonstrate verification or certification. Use concrete MASVS controls and repository evidence for mobile acceptance. The user's initial priority is credential handling, authentication and authorization, network protection, binary resilience and private storage. This is a project priority, rather than a claim of a universal exploitability ranking.

## Related requirements

- [Accounts and privacy](accounts-privacy.md)
- [Architecture and synchronization](app-architecture.md)
- [Transactions](transactions.md)
- [Access levels](access-levels.md)
- [Assistant platform plan](financial-assistant-platforms.md)

## Mobile requirements for this batch

| Area | Required behavior | Verification evidence |
|---|---|---|
| Credentials and storage | Keep secrets and private records out of source, logs, shared preferences and unintended backups. Use established OS-backed storage and existing supported libraries. Separate account data from device settings. | Owning storage code, migrations, backup configuration and tests without secret values in output. |
| Authentication and access | Preserve supported sign-in and offline guest flows. Isolate account ownership and fail closed on authorization errors. Enforce remote ownership on the backend. Local feature flags and local biometrics do not establish server permission. | Session tests, server rules and rule tests where available. Distinguish repository evidence from deployed configuration. |
| Networking | Preserve normal certificate validation in production. Reject unintended cleartext traffic and unrestricted certificate callbacks. Avoid adding certificate pinning without a sustainable update and recovery design. | Runtime policy tests and Android/iOS transport configuration. |
| Inputs and platform boundaries | Validate URLs, deep links, intents and WebView navigation at their entry points. Keep components and permissions limited to required flows. | Positive and negative functional tests for permitted inputs and rejected inputs. |
| Privacy | Request permissions only when needed. Defer location prompts while offline. Clear prior account views and drafts. Prevent PII, credentials and financial content from reaching diagnostic logs. | Permission, logout and redaction tests. |
| Integrity and exceptions | Preserve reconciliation locks, complete related financial writes together and roll back failures. Avoid displaying internal exception details. | Existing financial regression tests and additional exceptional-condition tests. |
| Supply chain and release | Review dependencies and CI permissions, use reproducible dependency resolution and protect signing credentials. Record security checks with actionable findings. | Workflow configuration and checks that do not trigger distribution. |
| Resilience | Review release build protection, debug settings and attestation capabilities. Choose enforcement according to the app's supported devices and recovery requirements. | Configuration and functional tests. Native release verification remains separately documented. |

## Future Flutter Web requirements

Before web implementation, establish server-enforced authorization, session and browser storage policy, input validation, deployment headers, CORS/CSP policy, CSRF protection where applicable, logging, dependency controls and transaction integrity. Mobile controls do not automatically establish web protection. Do not scaffold, deploy or change web runtime behavior in this batch.

## Acceptance and delivery

For each change, record the applicable risk, owning source, behavior, tests and any deployment dependency. Preserve constructor injection, controlled composition roots and the SDK's project-blind boundary. Do not silently replace the supported login or guest experience with new authentication requirements. Do not enable a new enforcement mechanism that lacks a recovery design.

The user approved clearing Firestore SDK persistence before the next account signs in. Login routing waits for successful cleanup, and interrupted cleanup is recovered before syncing. See accounts-privacy.md for the flow and acceptance checks.
