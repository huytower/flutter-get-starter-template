# OWASP Android/iOS — trạng thái và bằng chứng hiện tại

Đây là nguồn duy nhất ở cấp app cho finding OWASP, kết quả kiểm tra, lộ trình
implementation và gate còn mở. Code hiện tại là nguồn chuẩn về hành vi.
[Yêu cầu bảo mật](business_requirements/application-security.md) giữ policy ổn định;
[SDK guide](../shared/cc_core_sdk/integrate_OWASP.md) giữ trách nhiệm tái sử dụng.
Ba bản handoff/remediation/compatibility OWASP trùng lặp đã được bỏ; xem Git history
khi cần checkpoint cũ.

## Checkpoint 27/12/2026

Candidate đã phát hành: app `bf2ec079b545f53a21ad47a3d4a14b91058d3068`; SDK
`b063fbf304acf529c5e3d6bd360ebc2ea174351d` trên main.
Parent pointer khớp SDK; agent không đổi branch/pointer. Implementation P1–P6
nằm trong `72e55cae`; `033e416c` bổ sung CI gate; `bf2ec079` đồng bộ FlutterFire.

**[CI/CD #206](https://github.com/huytower/flutter-get-starter-template/actions/runs/52117142646)
đã hoàn tất thành công**: quality/backend qua; Android build **231** upload Play
Alpha; iOS build **155** archive, ký IPA và upload App Store Connect/TestFlight.
PR smoke job được skip đúng điều kiện push. TestFlight upload thành công không
đồng nghĩa Apple đã xử lý xong hoặc duyệt phát hành công khai.

Run #205 phát hiện native pins Firebase iOS SDK 13.1.1/13.3.0 xung đột. Lockfile
đã đồng bộ FlutterFire và platform interfaces lên bộ SDK 13.3.0; root test kiểm
Swift package constraints đã qua. iOS #206 lần đầu không được GitHub cấp hosted
runner; chỉ retry job iOS, giữ các kết quả qua của cùng commit, rồi hoàn tất.

**CI/CD đã nghiệm chứng; kiểm thử an toàn dữ liệu trên thiết bị và financial
production cutover vẫn chưa nghiệm thu.** Không deploy backend hoặc migrate account thật.
`ENABLE_FINANCIAL_COMMANDS=false` vẫn là baseline. Cờ compile-time chỉ chọn đường
client, không phải quyền server hoặc remote kill switch.

## Mô hình môi trường được xác nhận

Người dùng xác nhận chỉ có **dev/debug local** và **production/release qua CI/CD**;
không có UAT/staging độc lập. Firebase cấu hình trong Android prod là `sosachxin`.
Debug là chế độ build, không tự tạo backend cách ly: nếu dùng config này, app vẫn
kết nối production. Test phá hủy/tổng hợp hiện chỉ chạy `demo-mobile-ownership`
emulator; không chạy chúng vào production.

Phạm vi được duyệt hiện tại: kiểm Node 22, cấu hình secret/CI, commit/push và theo
dõi CI/CD Android/iOS đến kết quả. Backend deploy, migration và thay đổi dữ liệu
production vẫn nằm ngoài lượt này.
Người dùng tự nhập archive secret vào GitHub và giữ bản riêng trong password manager.

Kiểm metadata ngày 27/12: production Functions hiện liệt kê `relaySlack`
(`asia-southeast1`, Node 22); bốn financial Functions mới chưa xuất hiện.
Không đọc ledger/account records hoặc thay đổi Functions/Rules trong kiểm tra này.
Sau khi người dùng xác nhận nhập, metadata GitHub đã có repository secret
`SYMBOLS_ARCHIVE_PASSWORD`. Người dùng giữ trách nhiệm bản khôi phục riêng;
không đọc lại giá trị GitHub hoặc giá trị của secret khác. Presence chưa chứng minh
archive recovery. Preflight/build/archive đã qua trên cả hai nền tảng; việc khôi
phục bằng bản password-manager riêng và crash symbolication thật vẫn chưa kiểm.

Artifact ciphertext của run #206, retention 90 ngày, metadata expiry **27/03/2027**:

| Nền tảng / build | GitHub artifact ID | Kích thước ZIP |
|---|---|---|
| Android 231 | 17981105511 | 5.746.122 bytes |
| iOS 155 | 17982390752 | 2.216.435 bytes |

Tên artifact là `dart-symbols-{android|ios}-206-bf2ec079b545f53a21ad47a3d4a14b91058d3068`;
chỉ upload `.gpg`. Manifest mã hóa giữ SHA artifact app và symbol hashes.
Giữ bản riêng trước khi Actions hết retention; không coi đây là backup vĩnh viễn.

## Bằng chứng đã chạy

| Kiểm tra | Kết quả quan sát |
|---|---|
| melos bootstrap và melos run gen | Qua; DI cho FirebaseFunctions/account deletion được sinh lại |
| melos run analyze + root flutter analyze | Qua 17 packages và root app; không có analyzer issues |
| App Shell flutter test | 84 qua ở CI #206, gồm Firebase Apple SDK compatibility, release/backend gate, GPG archive round-trip, TLS environment, QA guard và i18n |
| app_config flutter test | 39 qua, gồm migration/checkpoint/key failure/retry |
| melos run test | CI #206: 1.603 qua trong 16 packages và 84 root tests; tổng 1.687 qua, 1 skip khai báo sẵn ở domain_features, 0 fail |
| domain_features toàn bộ | 944 qua, 1 skip; gồm regression Standard/Pop, CcReferenceWindows và account deletion/currency queue |
| cc_micro_features flutter test | 48 qua, gồm WebView và auth; không cộng riêng các lượt chạy lại |
| cc_sdk_slack flutter test | 22 qua |
| Firebase message-relay adapter | 9 qua |
| Backend policy/Rules/actual Functions và Auth trigger | 31 qua, 0 fail, 0 skip trên demo emulator với Node 22.24.0; emulator xác nhận node@22 |
| Slack server schema/limiter/delivery | 4 qua trên Node 22.24.0; không gửi Slack thật |
| Migration dry-run | Fixture sổ rỗng tổng hợp: ready-for-staging-review; đây là tên status của reviewer, không có staging đã tạo và không ghi cloud |
| Encrypted symbol archive | Local GPG round-trip với fixture qua; CI #206 tạo/upload archive thật Android 231 + iOS 155; chưa kiểm restore với bản key riêng hoặc symbolicate crash thật |
| Release configuration bổ sung | 5 test qua và 1 native Firebase version guard, đã nằm trong 84 App Shell; analyzer sạch |
| Native build/signing/upload | Qua CI #206 trên Android và iOS; không chạy build/run/ADB local |
| Nghiệm thu thiết bị / financial production cutover | SKIPPED trong lượt sửa CI/CD; chưa thực hiện và không suy ra đạt từ build/upload |

Các lượt chạy lặp không được cộng vào tổng số ca khác nhau.
Node hệ thống vẫn là 24.15.0; lượt mới dùng Node 22.24.0 portable đã kiểm SHA-256,
không đổi runtime mặc định. Node 22 parity gate local đã qua cho code path được kiểm. Hai backend audit báo
0 vulnerabilities. Các dependency Realtime Database gián tiếp có engine yêu cầu
Node >=24.12 và tạo EBADENGINE khi cài mới; code Firestore/callable đang dùng vẫn
load và qua test trên Node 22. Không coi đây là bằng chứng tương thích toàn bộ
Firebase Admin API; cần giải quyết/đánh giá riêng trước backend deployment. Generator có cảnh báo dependency cross-package (ví dụ
CcCrashReporter); analyzer và startup DI test qua. Không che các cảnh báo đó bằng
việc coi code generation là native build.

## Finding và kết quả implementation

1. **Backend mailbox đã được thay thế đúng protocol.**
   Callable cũ ghi `{ok:true}` không có ledger effects đã được thay bằng
   document-created trigger. Policy kiểm schema, ngày cũ, cutoff, linked pairs,
   revision, reconcile/undo, loan và currency. Effects + revision + terminal result
   commit nguyên tử; rejection không đổi ledger; trigger redelivery không ghi trùng.
   [Runbook](../security/firebase/README.md) mô tả nguồn và cách chạy lại.
2. **Product flows đã được nối local.**
   Profile hiển thị pending/rejected và lý do; confirmed balances được khôi phục,
   đề xuất được giữ trong encrypted application box. Bỏ đề xuất cần xác nhận rõ;
   không tự tạo ID mới cho business rejection. setCurrency trước close đi qua
   command, không chạy local rebase trên sổ migrated. Sau close, picker chỉ so sánh
   tỷ giá hiển thị; đơn vị ghi sổ và biểu mẫu giữ nguyên. Đây không phải cam kết
   mọi màn hình đều đổi sang một đồng tiền hiển thị khác.
3. **Xóa tài khoản migrated có workflow server.**
   Auth/App Check, re-auth gần đây và guard expectedUid ngăn xóa nhầm tài khoản.
   Fence chặn writes trước cleanup; marker tối thiểu hỗ trợ retry và được Auth-delete
   trigger dọn sau khi Auth account bị xóa. Không giữ ledger/profile trong marker.
   Hủy provider sheet và native auth vẫn cần nghiệm thu thiết bị.
4. **P1 quality gate đã sửa.**
   Import currency test, lint bootstrap/tooling và fixture release entrypoint được
   sửa theo code thật. Regression mở rộng phát hiện fake Profile thiếu trạng thái
   đăng nhập; fixture được sửa để kiểm đúng sheet có mục đánh giá cho người đã đăng nhập.
5. **Distribution build/signing/symbol đã qua CI #206.**
   PR compile unsigned bằng ANDROID_COMPILE_ONLY; distribution bắt buộc release
   key và không fallback debug. Hai Fastlane có obfuscation/split-debug-info và
   archive mã hóa trước store upload. Sau phê duyệt mới, CI đã nối secret/tool
   preflight và upload chỉ *.gpg, Action pin SHA, retention 90 ngày. Bản Android/iOS
   đã ký, upload store và lưu ciphertext thành công; PR compile là cấu hình riêng.
   [Custody policy](CICD_SETUP.md) giữ điều kiện secret, quyền và lưu dài hạn.
6. **Native và rollout gate vẫn mở.**
   Bản ký đã build/upload qua CI; chưa kiểm artifact security scan, thiết bị,
   backup/restore/transfer, lock/reboot, disk-full thật,
   kill process, old client/two-device theo rollout production được duyệt, maximum-ledger
   timing hoặc symbolication trên crash thật. Không bật command path trước các gate.
7. **Relay giữ phạm vi guest hiện hữu.**
   App Check, schema, payload bounds và limiter theo instance vẫn có; delivery
   từ chối redirect, timeout 10 giây và không ack khi Slack/network lỗi.
   App Check rejection trên service đã deploy, credential revocation, shared quotas,
   durable dedup và delivery thật chưa được chứng minh.

## Ranh giới rủi ro còn phải kiểm

| Vùng | Cơ chế trong source | Bằng chứng còn thiếu trước nghiệm thu OWASP / command cutover |
|---|---|---|
| TLS/network — M5/M8 | EnvironmentRunner từ chối disableSsl; URI/HTTPS:443 policy; native XML/plist | Flags artifact, native provider/FX connectivity và transport thực |
| WebView — M4/M8 | HTTPS origin/port/path, bundled-document policy | Redirect/subresource/back thực; URL ebook hợp lệ theo yêu cầu sản phẩm |
| Credential/diagnostic — M1/M6 | Secret Slack phía server; debug logger guard; redaction/backoff tests | Thu hồi webhook cũ, artifact scan, native delivery và retention thực |
| Permission — M6/M8 | Đã bỏ broad shared-storage permissions | Merged manifest, picker/microphone/location/notification trên OS tối thiểu |
| Storage/backup — M9/M6 | Bảy encrypted boxes, OS-backed key, backup exclusions | Secure storage/file protection/restore/transfer thật |
| Authorization — M3/A01 | Owner Rules, immutable mailbox, server policy và revision | IAM/App Check deployed, production canary được duyệt và migration cohort riêng |
| Supply chain/binary — M2/M7 | Lockfiles, pinned Actions, strict signing, obfuscation/archive | Clean runner, signing identity, symbolication, secret custody và archive restore |

Chưa triển khai root/jailbreak detection; App Check không chứng minh mọi MASVS
resilience control. Đây là review có phạm vi, không phải chứng nhận OWASP hoặc
kết luận về Rules/flags đang deploy. Lượt mới chỉ đọc metadata Functions production;
không đọc dữ liệu tài khoản và chưa xác minh deployed Rules/IAM/App Check.

## Control paths

```mermaid
flowchart LR
    App[Android / iOS] -->|TLS| Endpoints[Approved endpoints]
    App -->|URL / asset policy| Documents[WebView]
    App -->|App Check callable| Relay[Slack relay]
    App --> Storage[Encrypted Hive / OS key]
    App -->|Authenticated owner| Rules[Firestore Rules]
    Rules --> Mailbox[Immutable command]
    Mailbox --> Processor[Transaction policy]
    Processor --> Ledger[Effects + revision + terminal result]
```

Migration storage giữ originals authoritative trước committed marker; sau marker
phải finish forward. Key/file không đọc được phải giữ file và chặn mở không an toàn.
Logout/guest → login giữ discard/cleanup policy đã duyệt, không tự import guest.

<a id="implementation-phases"></a>

## Implementation theo phase trước nghiệm thu

| Phase | Implementation và gate local | Trạng thái |
|---|---|---|
| P1 — Quality gate | Sửa import/lint/fixture; analyzer và regression | Qua local và CI #206 |
| P2 — Build/signing/symbol | Unsigned PR, strict distribution, obfuscation, encrypted archive + CI custody | Build/sign/upload + archive qua CI #206; real-key recovery/symbolication còn mở |
| P3 — Backend mailbox | Trigger, transaction/revision/policy, Rules và real emulator trigger | Hoàn tất local; chưa deploy |
| P4 — Product integration | Pending/rejected, currency, deletion, loan/pair/cascade, session guards và DI | Hoàn tất local; regression mở rộng qua |
| P5 — Mobile boundary/QA | Storage/oracle, QA guard, TLS/WebView, reporter/adapter/server tests | Hoàn tất kiểm tra local; native gate còn mở |
| P6 — Candidate/evidence | Cập nhật tài liệu, runtime/flags, dry-run tổng hợp và checklist nghiệm thu | Có evidence CI #206; nghiệm thu thiết bị/financial cutover còn BLOCKED theo đầu vào bên dưới |

Phê duyệt mới cho phép push qltc và native build/phân phối qua CI/CD với baseline
false. Các mục nghiệm thu thiết bị, backup/restore, crash symbolication và
production financial cutover được ghi **SKIPPED trong lượt sửa CI/CD**, vẫn là gate
chưa đạt của phạm vi OWASP tương ứng. Không dùng CI xanh để kết luận đã nghiệm thu
OWASP hoặc cho phép bật command-enabled candidate. Không chạy build/run/ADB local,
deploy backend hay migration dữ liệu thật trong lượt này.

### P3/P4 — Điều kiện đối chiếu

Bám [contract D1–D5](FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md),
[transactions](business_requirements/transactions.md),
[reconciliation](business_requirements/reconciliation.md),
[accounts/privacy](business_requirements/accounts-privacy.md) và
[wallet/debt](business_requirements/wallets-investments-debt.md).

- Stored original date quyết định edit window; không dời ngày để mở khóa.
- Weekly cycle dùng time zone tài khoản; đổi audit day giữ cutoff cũ.
- Undo chỉ latest/current policy-cycle; hasEverReconciled không bị xóa.
- New loan và initial disbursement cùng transaction; hoàn trả không vượt issued.
- Archive wallet/loan giữ tham chiếu lịch sử; xóa đủ các vế mở liên kết.
- Rejection giữ đề xuất, restore confirmed và cần xử lý rõ; không silent rebase.
- A không được áp dụng kết quả vào B; cleanup SDK phải xong trước login tiếp.
- Rule prototype chỉ owner tạo request; state/result/ledger migrated chỉ server ghi.

### P6 — Checklist trước nghiệm thu được giao riêng

1. Candidate CI #206 là `bf2ec079`, SDK `b063fbf3`, lockfile đã commit và command
   flag false. Device acceptance phải gắn đúng artifact/hash và signing identity;
   không lấy kết quả của một revision áp dụng sang revision khác.
2. Repository archive secret đã được người dùng provision và preflight đã qua.
   Android/iOS #206 đã tạo/upload ciphertext. Kiểm khôi phục với bản password-manager
   và lưu dài hạn vẫn chưa nghiệm thu; không đưa secret vào evidence/dart-defines.
3. Node 22.24.0 đã qua local và clean runner #205/#206 với pin runtime/CLI và demo
   emulator. Manual dispatch mặc định release=false chỉ kiểm tra. Representative
   capacity/transaction timing vẫn chưa đo; không suy ra từ unit/emulator tests.
4. Review dữ liệu migration tổng hợp. Reviewer hiện từ chối lịch sử reconciliation
   có chain chưa xác minh, tombstones, malformed/mixed currency và thiếu prior-undo
   evidence. ready-for-staging-review không phải quyền migrate account thật.
5. Không yêu cầu một staging chưa tồn tại. Trước rollout production cần review
   deployed Rules/Functions/App Check/IAM, snapshot/restore và phạm vi test accounts.
   Sau phê duyệt riêng mới deploy backend với flag=false, kiểm canary trên các UID
   tổng hợp được duyệt; chưa migrate tài khoản thật. Sau đó mới duyệt cohort và
   command-enabled artifact. Không reopen direct writes để rollback.
6. Chốt Android/iOS, OS, R0/R1/Q1 cùng signing identity và nơi lưu evidence theo
   [kế hoạch nghiệm thu bản ký](SIGNED_RELEASE_DATA_SAFETY_PLAN.md).
   Mỗi ca cần expected/actual và artifact hash. Thiếu đầu vào giữ gate BLOCKED.

Baseline đã phát hành qua CI. Chỉ đánh dấu nghiệm thu an toàn dữ liệu/financial
cutover đạt sau các ca thiết bị và rollout tương ứng. CI không tạo UAT/staging.
