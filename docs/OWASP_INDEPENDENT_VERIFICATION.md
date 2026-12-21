# OWASP Android/iOS — independent verification

Review of the shared working tree on 21 December 2026. The user confirmed another session owns implementation and requested this session to review and verify. This review adds this evidence report. Runtime changes belong to the implementation session. Results describe the source observed during these checks, while concurrent edits may continue.

## Scoring

Both scores use 1–10. Security exposure scores describe the conditional consequence of the identified gap before its control, with 1–3 low, 4–6 moderate, 7–8 high and 9–10 very high. Change impact scores describe regression consequences when implementing the control incorrectly. These are engineering assessments for this application. They are independent of CVSS and OWASP scoring. A category mapping identifies a relevant risk and requires source/deployment evidence before concluding a production vulnerability.

## Findings by plan item

| Item | Applicable security risk and cause | Current evidence and remaining verification | Exposure /10 | Change impact /10 |
|---|---|---|---|---|
| 1. TLS and network | M5 Insecure Communication; M8 Security Misconfiguration. A certificate bypass or unintended cleartext path can expose network traffic. | EnvironmentRunner rejects disableSsl. Dio validates URI and enforces HTTPS:443 when configured. ENFORCE_HTTPS_443 remains configurable. Check the actual release setting, native transport policies and provider/FX connectivity on signed Android/iOS builds. | 8 conditional | 6 |
| 2. WebView | M4 Insufficient Input/Output Validation; M8. Broad navigation allows unapproved content to enter a privileged document view. | HTTPS origin/port/path policy and separate bundled-document navigation policy are present. Seven policy tests passed in this review. Localized legal JavaScript and sibling assets remain supported. Native redirects, back navigation, real ebook content and HTML subresources still require verification. | 6 conditional | 5 |
| 3. Slack credentials and delivery | M1 Improper Credential Usage; M6 Inadequate Privacy Controls. A packaged webhook grants posting access and diagnostic content can contain private data. | App still creates direct reporters from dart-defines. CI excludes webhook values. A release relay is pending, leaving Slack delivery incomplete for that CI path. Crashlytics remains wired. The proposed server relay needs a real contract, authorization/attestation, validation, redaction, quotas and delivery verification. | 7 conditional | 6 |
| 4. Platform permissions | M6; M8. Broad storage permissions provide access beyond the application's required flows. | Main Android source uses camera, audio, foreground location, biometric and notification permissions, with broad storage permissions removed. Verify merged distribution manifest, minimum supported OS and real picker/permission flows. Source alone cannot establish permission behavior on devices. | 4 conditional | 4 |
| 5. Backup and file protection | M9 Insecure Data Storage; M6. OS backups can retain private local stores or restore device-bound files without their usable key. | Android has rules for both cloud backup and device transfer and an older-format backup rules file. allowBackup=true delegates exclusion to those rules. iOS excludes Documents, Application Support and Caches and sets file protection. Guest stays local, pending waits for internet, and another device reloads server-confirmed data for its UID. Native backup/restore, lock/reboot behavior and precise artifact paths remain unverified. | 5 conditional | 7 |
| 6. Hive encryption and migration | M9; MASVS-CRYPTO-2 for key management. Plaintext local ledgers expose financial data if their files become accessible. Migration failures can destroy access to valid records. | Seven sensitive boxes use a shared opener and Hive's supported cipher. Secure storage holds a generated device key. Migration compares complete generated-adapter serialization before a group commit marker, then completes swaps forward. Fourteen migration tests and two seven-box real-model fixtures passed. Actual process kill, disk exhaustion, native key access and large-ledger startup timing remain open. | 6 conditional | 9 |
| 7. Firestore authorization | M3 Insecure Authentication/Authorization; web/backend A01 Broken Access Control. Client checks alone cannot enforce ownership or entitlement changes. | Candidate rules enforce UID ownership and restrict client changes to hasPaidVip. Rules source continues to allow the owner to write financial records, so closed-period immutability still depends on client logic. Server enforcement needs an authoritative period policy compatible with supported clients. This review did not deploy or independently re-run rules tests against an emulator or production. | 9 if server controls are absent | 8 |
| 8. Supply chain, signing, binary protection and logs | M2 Inadequate Supply Chain Security; M7 Insufficient Binary Protections; M6. Mutable build inputs, incorrect signing and sensitive diagnostics create different risks. | Workflow action revisions, dependency lockfile, release signing selection, Android minification/resource shrinking and release logging restrictions are present. Missing upload keys select an unsigned artifact. Dart obfuscation is not shown in the inspected Android build command. Native artifact/signature checks, dependency vulnerability inventory and clean-checkout multi-platform CI remain open. | 7 conditional | 6 |

Exposure for item 7 describes the consequence when server controls are absent. The candidate source already contains ownership controls. This score does not establish that deployed production rules permit cross-account access.

## Representative control paths

```mermaid
flowchart LR
    App[Android / iOS] -->|1 TLS| Network[Approved network endpoints]
    App -->|2 URL and asset policy| Docs[WebView documents]
    App -->|3 authenticated relay pending| Relay[Server relay]
    Relay --> Slack[Slack credential on server]
    App -->|4 permission at point of use| OS[OS capability]
    App -->|5 backup exclusions| Backup[OS backup / transfer]
    App -->|6 shared encrypted opener| Hive[Local ledger and pending]
    App -->|7 authenticated UID| Rules[Firestore server rules]
    Rules --> Cloud[Account cloud data]
    CI[8 reviewed dependencies and signing] --> App
```

The relay path is the outstanding proposal. The diagram represents intended control boundaries, including that pending work.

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
| app_config migration/recovery tests | 14 passed |
| App Shell real-model migration, bootstrap and environment transport selection | 4 passed, including two full seven-box fixtures |
| Domain Firestore tests, transaction local batch and investment pair edit | 26 passed |
| Generic WebView and bundled legal navigation policies | 7 passed |
| app_config flutter analyze --no-pub | No issues found |
| Root flutter analyze --no-pub | Failed with one error and one info diagnostic, described below |
| Parent git diff --check | Passed |

The first WebView invocation included a mistyped test filename and failed to load that file. The corrected command ran both existing policy files and all seven tests passed.

Root analysis completed with `ambiguous_import` at `modules/bridge/test/di_registration_test.dart:9`: both flutter_test and injectable expose `test`. It also reported `prefer_const_constructors` at `test/core/startup_di_test.dart:27`. These diagnostics prevent declaring the current workspace analyzer-clean. The implementation owner should disambiguate the injectable import and use the eligible const constructor, then rerun analysis. This review preserves those concurrently edited files.

Migration tests cover offline fresh install, complete application ownership/pending fields, serialization comparison, retry before commit, partially swapped groups after commit, missing replacements, missing/wrong key, malformed state, ambiguous backups and key-store failure. Real fixtures include all seven box types, financial metadata, soft deletes, investment pairs, reconciliation allocations, loan installments and writes after migration/restart. Recovery tests reconstruct interrupted states in a temporary directory. Physical process termination and native filesystem durability have separate acceptance requirements.

The record codec uses two Hive CE implementation imports. Current real-model compatibility tests pass with the resolved dependency. Any Hive CE upgrade requires rerunning these tests. This remains a maintenance dependency.

## Completion boundary

Local evidence supports the implemented storage controls and exercised financial/session paths. Full OWASP integration remains partial because release Slack delivery, deployed/server business authorization, signed native acceptance and release artifact verification have outstanding dependencies. The current tests establish the assertions exercised and do not establish all Android/iOS user flows or all security controls.

## References

- [OWASP Mobile Top 10](https://owasp.org/www-project-mobile-top-10/)
- [MASVS-STORAGE-1](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-1/)
- [Android Auto Backup](https://developer.android.com/identity/data/autobackup)
- [Hive CE API](https://pub.dev/documentation/hive_ce/latest/hive_ce/)
- [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage)
- [Implementation evidence and device acceptance](OWASP_MOBILE_REMEDIATION.md)
- [Compatibility plan and prior checkpoints](OWASP_MOBILE_COMPATIBILITY_PLAN.md)
