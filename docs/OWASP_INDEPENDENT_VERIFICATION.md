# OWASP Android/iOS — independent verification

Reverified at app revision `1d840eea` and SDK revision `0130690f` after the integration updates. Both working trees were clean before this review and the parent SDK pointer matched. This session updates review documentation. All results below refer to the inspected local revision. Production deployment state and native device behavior require their own evidence.

## Notes (session decisions)

- M7 root/jailbreak detection: not implemented client-side; reliance on Firebase App Check (Play Integrity / DeviceCheck) server-side integrity signals. Client-side detection considered redundant and false-positive prone. Revisit only if a concrete threat model requires it.
- M7 Dart obfuscation: CI build command now includes `--obfuscate --split-debug-info=build/symbols`; verified on next workflow run.
- M3 backend: financial command enforcement runs via Firebase Cloud Functions; source/tests to be restored or hosted in owning backend repo with commit SHA recorded here when available.

Root `flutter analyze --no-pub` completed with **No issues found**. Eight test selections completed with **163 passed**. The earlier ambiguous import and const diagnostics are fixed in the inspected source and are superseded by this run.

The remaining release gates include the financial command backend source/test gap, activation and staging, native upgrade/key/backup acceptance, mobile Slack end-to-end delivery and signed artifact inspection. The local checks support the exercised behavior. Full mobile security acceptance remains partial.

### Findings requiring follow-up

1. **High activation impact — backend source and test checkpoint cannot be reproduced.** `security/firebase/package.json` sets `main` to `functions/index.mjs`, but that file and the backend Node test files are absent. The backend verification record explicitly documents their removal. Candidate Rules and Dart outbox tests remain. Restore the reviewed source/tests or supply a verified owning backend repository before deployment or counting the historical 29 emulator cases as freshly verified. This review did not restore files removed by the user.
2. **High activation impact — the financial command path is disabled.** `PrjEnv.enableFinancialCommands` defaults to false and `env/prod.example.json` explicitly sets it false. Current local success does not activate server-enforced closed-period protection for real users. The existing staged rollout requirements for pending/rejection UI, currency flows, account deletion and migration still apply.
3. **Native acceptance remains open.** Fake-key-store and reconstructed interruption tests pass, but actual secure storage, process kill, disk exhaustion, reboot/lock behavior, old signed clients and two-device workflows have not been executed in this review. Startup time for large ledgers is unmeasured.
4. **Documentation drift corrected here.** The old report still described direct Slack webhook delivery and a pending relay. Current source injects the Firebase callable relay and removes direct transport/build inputs. Device delivery and artifact inspection remain to be observed. The historical production checkpoint in SLACK_RELAY_MIGRATION.md was not independently rechecked against the live service during this run.

## Scoring

Both scores use 1–10. Security exposure scores describe the conditional consequence of the identified gap before its control, with 1–3 low, 4–6 moderate, 7–8 high and 9–10 very high. Change impact scores describe regression consequences when implementing the control incorrectly. These are engineering assessments for this application. They are independent of CVSS and OWASP scoring. A category mapping identifies a relevant risk and requires source/deployment evidence before concluding a production vulnerability.

## Findings by plan item

| Item | Applicable security risk and cause | Current evidence and remaining verification | Exposure /10 | Change impact /10 |
|---|---|---|---|---|
| 1. TLS and network | M5 Insecure Communication; M8 Security Misconfiguration. A certificate bypass or unintended cleartext path can expose network traffic. | EnvironmentRunner rejects disableSsl. Dio validates URI and enforces HTTPS:443 when configured. ENFORCE_HTTPS_443 remains configurable. Check the actual release setting, native transport policies and provider/FX connectivity on signed Android/iOS builds. | 8 conditional | 6 |
| 2. WebView | M4 Insufficient Input/Output Validation; M8. Broad navigation allows unapproved content to enter a privileged document view. | HTTPS origin/port/path policy and separate bundled-document navigation policy are present. Seven policy tests passed in this review. Localized legal JavaScript and sibling assets remain supported. Native redirects, back navigation, real ebook content and HTML subresources still require verification. | 6 conditional | 5 |
| 3. Slack credentials and delivery | M1 Improper Credential Usage; M6 Inadequate Privacy Controls. A packaged webhook grants posting access and diagnostic content can contain private data. | App now injects relaySlack in asia-southeast1. Direct webhook SDK transport and app configuration inputs are removed. Callable acknowledgement, rejection/backoff, redaction and reporter tests pass. Local server source enforces App Check and a per-instance limiter; guest reporting remains supported. Verify guest/signed-in mobile delivery, old webhook revocation and new artifact contents. | 7 conditional | 6 |
| 4. Platform permissions | M6; M8. Broad storage permissions provide access beyond the application's required flows. | Main Android source uses camera, audio, foreground location, biometric and notification permissions, with broad storage permissions removed. Verify merged distribution manifest, minimum supported OS and real picker/permission flows. Source alone cannot establish permission behavior on devices. | 4 conditional | 4 |
| 5. Backup and file protection | M9 Insecure Data Storage; M6. OS backups can retain private local stores or restore device-bound files without their usable key. | Android has rules for both cloud backup and device transfer and an older-format backup rules file. allowBackup=true delegates exclusion to those rules. iOS excludes Documents, Application Support and Caches and sets file protection. Guest stays local, pending waits for internet, and another device reloads server-confirmed data for its UID. Native backup/restore, lock/reboot behavior and precise artifact paths remain unverified. | 5 conditional | 7 |
| 6. Hive encryption and migration | M9; MASVS-CRYPTO-2 for key management. Plaintext local ledgers expose financial data if their files become accessible. Migration failures can destroy access to valid records. | Seven sensitive boxes use a shared opener and Hive's supported cipher. Secure storage holds a generated device key. Migration compares complete generated-adapter serialization before a group commit marker, then completes swaps forward. Fourteen migration tests and two seven-box real-model fixtures passed. Actual process kill, disk exhaustion, native key access and large-ledger startup timing remain open. | 6 conditional | 9 |
| 7. Firestore authorization | M3 Insecure Authentication/Authorization; web/backend A01 Broken Access Control. Client checks alone cannot enforce ownership or entitlement changes. | Candidate Rules now distinguish administrator-migrated accounts, block their direct financial writes and permit owner command creation. Dart command/outbox/projection tests pass. The flag remains false by default, required backend source/tests are absent, and product/staging activation is pending. Historical emulator results were not rerun here. | 9 if server controls are absent | 8 |
| 8. Supply chain, signing, binary protection and logs | M2 Inadequate Supply Chain Security; M7 Insufficient Binary Protections; M6. Mutable build inputs, incorrect signing and sensitive diagnostics create different risks. | Workflow action revisions, dependency lockfile, release signing selection, Android minification/resource shrinking and release logging restrictions are present. Missing upload keys select an unsigned artifact. Dart obfuscation is not shown in the inspected Android build command. Native artifact/signature checks, dependency vulnerability inventory and clean-checkout multi-platform CI remain open. | 7 conditional | 6 |

Exposure for item 7 describes the consequence when server controls are absent. The candidate source already contains ownership controls. This score does not establish that deployed production rules permit cross-account access.

## Representative control paths

```mermaid
flowchart LR
    App[Android / iOS] -->|1 TLS| Network[Approved network endpoints]
    App -->|2 URL and asset policy| Docs[WebView documents]
    App -->|3 callable with App Check| Relay[Server relay]
    Relay --> Slack[Slack credential on server]
    App -->|4 permission at point of use| OS[OS capability]
    App -->|5 backup exclusions| Backup[OS backup / transfer]
    App -->|6 shared encrypted opener| Hive[Local ledger and pending]
    App -->|7 authenticated UID| Rules[Firestore server rules]
    Rules --> Cloud[Account cloud data]
    CI[8 reviewed dependencies and signing] --> App
```

The callable relay is wired locally. The financial command cutover and native acceptance remain pending. This diagram represents control boundaries without asserting production enforcement.

```mermaid
sequenceDiagram
    participant Boot
    participant Old as Original seven boxes
    participant New as Encrypted temporary boxes
    participant Marker as Durable migration marker
    participant App as Readers / writes / sync
    Boot->>Old: Read through registered adapters
    Boot->>New: Copy detached records and flush
    Boot->>New: Reopen and compare every serialized record
    alt Comparison fails before commit
        Boot->>Old: Keep originals authoritative
        Boot-->>App: Block startup and retain data for retry
    else Every box verified
        Boot->>Marker: Install committed state through next-file rename
        Boot->>New: Finish all file swaps and validate
        Boot->>Old: Remove plaintext backups
        Boot-->>App: Configure encrypted opener and continue
    end
    Note over Boot,Marker: Restart before commit retries from originals
    Note over Boot,App: Restart after commit finishes forward
```

```mermaid
flowchart TD
    Ledger[Local records] --> Guest{Owner}
    Guest -->|Guest| Local[Continue local and recommend login]
    Guest -->|Signed in| Pending[Pending records and deletes]
    Pending --> Internet{Internet available}
    Internet -->|No| Wait[Retain local pending within current session]
    Wait --> Internet
    Internet -->|Yes| Compare[Apply existing datetime conflict policy]
    Compare --> Server[Server-confirmed account data]
    Server --> NewDevice[Same UID can reload on another device]
```

Explicit logout retains the previously approved discard/cleanup policy. This flow describes pending records within the active session.

## Independently executed verification

| Check | Result |
|---|---|
| Complete app_config suite | 20 passed, including 14 migration/recovery tests |
| Complete App Shell suite | 43 passed, including real-model migration, startup DI, relay wiring and existing UI tests |
| Domain Firestore, financial failure, transaction batch, investment pair and account settings race tests | 49 passed |
| Complete SDK Slack suite | 22 passed |
| SDK Firebase callable relay tests | 9 passed |
| Generic WebView and bundled legal navigation policies | 7 passed |
| Complete bridge suite | 9 passed |
| Dio transport policy tests | 4 passed |
| Root flutter analyze --no-pub | No issues found, 116.6 seconds |
| Parent and SDK git diff --check | Passed |

The earlier ambiguous injectable/test import now uses `show GetItHelper`; the startup test uses `const CcNoopAnalytics()`. Both regressions are resolved. The App Shell/bridge test harnesses still emit missing-localization warnings while assertions pass. This verification ran the selections above, rather than the full Melos test matrix. No runtime source, generated DI, Firebase deployment or release was changed.

Migration tests cover offline fresh install, complete application ownership/pending fields, serialization comparison, retry before commit, partially swapped groups after commit, missing replacements, missing/wrong key, malformed state, ambiguous backups and key-store failure. Real fixtures include all seven box types, financial metadata, soft deletes, investment pairs, reconciliation allocations, loan installments and writes after migration/restart. Recovery tests reconstruct interrupted states in a temporary directory. Physical process termination and native filesystem durability have separate acceptance requirements.

The record codec uses two Hive CE implementation imports. Current real-model compatibility tests pass with the resolved dependency. Any Hive CE upgrade requires rerunning these tests. This remains a maintenance dependency.

## Completion boundary

Local evidence supports storage, relay wiring and exercised financial/session paths. Full OWASP integration remains partial because mobile Slack end-to-end delivery, reproducible financial command backend verification, staged activation, native acceptance and release artifact inspection have outstanding dependencies. The current tests establish the assertions exercised and do not establish all Android/iOS user flows or all security controls.

## References

- [OWASP Mobile Top 10](https://owasp.org/www-project-mobile-top-10/)
- [MASVS-STORAGE-1](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-1/)
- [Android Auto Backup](https://developer.android.com/identity/data/autobackup)
- [Hive CE API](https://pub.dev/documentation/hive_ce/latest/hive_ce/)
- [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage)
- [Implementation evidence and device acceptance](OWASP_MOBILE_REMEDIATION.md)
- [Compatibility plan and prior checkpoints](OWASP_MOBILE_COMPATIBILITY_PLAN.md)
