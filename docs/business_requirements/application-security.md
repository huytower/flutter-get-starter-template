# Application security

Status is **Partial**. Security integration for Android and iOS was authorized on 20 December 2026. Flutter Web is **Planned** and is outside the current implementation batch.

The 21 December local remediation repairs Hive upgrades/recovery, aligns OS backup exclusions with device-bound keys, and guards bundled legal navigation while keeping language scripts and approved sibling links. Current evidence and release dependencies are in the [mobile compatibility plan](../OWASP_MOBILE_COMPATIBILITY_PLAN.md) and [remediation record](../OWASP_MOBILE_REMEDIATION.md). Slack relay migration was approved on 21 December and is implemented locally; see the [migration and acceptance checks](../SLACK_RELAY_MIGRATION.md). Production callable source was inspected, but mobile end-to-end delivery and new release artifact inspection remain required. Native upgrade/restore/lock tests, signed artifacts, startup timing and staging authorization remain required; local test results do not establish release completion.

The [server business authorization follow-up](../FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md) D1–D5 was **approved for local/emulator implementation on 21 December 2026; the local milestone was verified, but production activation is pending**. The app defaults to `ENABLE_FINANCIAL_COMMANDS=false`, meaning it continues using the existing sync path rather than sending real users through the new command path. This is a client feature flag, not server authorization. No production Rules/Functions deployment, real-data migration or release activation is implied. See the [contract checkpoint](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md) for the remaining staging and rollout gates.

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
