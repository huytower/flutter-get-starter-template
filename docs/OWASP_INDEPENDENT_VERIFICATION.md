# OWASP Android/iOS — trạng thái và bằng chứng hiện tại

Đây là nguồn duy nhất ở cấp app cho finding OWASP, kết quả kiểm tra, lộ trình
implementation và gate còn mở. Code hiện tại là nguồn chuẩn về hành vi.
[Yêu cầu bảo mật](business_requirements/application-security.md) giữ policy ổn định;
[SDK guide](../shared/cc_core_sdk/integrate_OWASP.md) giữ trách nhiệm tái sử dụng.
Ba bản handoff/remediation/compatibility OWASP trùng lặp đã được bỏ; xem Git history
khi cần checkpoint cũ.

## Checkpoint 27/12/2026

Baseline app `129213938d120ca8f5f93b91a75fb48c1666bb60`, SDK
`0130690f5b37dd2017fd603d3253c9fa1b97b6be` trên main, cộng diff local P1–P6.
Parent pointer SDK không đổi. Người dùng duyệt P1/P2, rồi duyệt các phase còn lại.
Chưa commit/push, chạy native build, upload, deploy hay migration tài khoản thật.

**Implementation local đã có; chưa nghiệm thu release/native/staging.**
`ENABLE_FINANCIAL_COMMANDS=false` vẫn là baseline. Cờ compile-time chỉ chọn đường
client, không phải quyền server hoặc remote kill switch.

## Bằng chứng đã chạy

| Kiểm tra | Kết quả quan sát |
|---|---|
| melos bootstrap và melos run gen | Qua; DI cho FirebaseFunctions/account deletion được sinh lại |
| melos run analyze | Qua toàn workspace packages; không có analyzer issues |
| App Shell flutter test | 82 qua, gồm cấu hình release, GPG archive round-trip, TLS environment, QA guard và i18n |
| app_config flutter test | 39 qua, gồm migration/checkpoint/key failure/retry |
| domain_features regression | 174 qua, gồm Standard/Pop trên toàn bộ CcReferenceWindows và account deletion/currency queue |
| cc_micro_features flutter test | 48 qua, gồm WebView và auth; không cộng riêng các lượt chạy lại |
| cc_sdk_slack flutter test | 22 qua |
| Firebase message-relay adapter | 9 qua |
| Backend policy/Rules/actual Functions và Auth trigger | 31 qua, 0 fail, 0 skip trên demo emulator |
| Slack server schema/limiter/delivery | 4 qua; không gửi Slack thật |
| Migration dry-run | Fixture sổ rỗng tổng hợp: ready-for-staging-review; không ghi cloud |
| Encrypted symbol archive | GPG thật với artifact/symbol giả; kiểm manifest, hash, decrypt và nội dung |
| Native Android/iOS, staging, signed artifact | Chưa chạy; không suy ra đạt từ các test trên |

Các lượt chạy lặp không được cộng vào tổng số ca khác nhau.
Node host local là 24.15.0; deployment engine khai báo 22. Cần chạy lại trên Node 22
trước khi duyệt staging. Generator có cảnh báo dependency cross-package (ví dụ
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
5. **Build/signing/symbol đã thống nhất local.**
   PR compile unsigned bằng ANDROID_COMPILE_ONLY; distribution bắt buộc release
   key và không fallback debug. Hai Fastlane có obfuscation/split-debug-info và
   archive mã hóa trước store upload. Sau phê duyệt mới, CI đã nối secret/tool
   preflight và upload chỉ *.gpg, Action pin SHA, retention 90 ngày.
   [Custody policy](CICD_SETUP.md) giữ điều kiện secret, quyền và lưu dài hạn.
6. **Native và rollout gate vẫn mở.**
   Chưa kiểm artifact đã ký, backup/restore/transfer, lock/reboot, disk-full thật,
   kill process, runtime Node 22, old client/two-device trên staging, maximum-ledger
   timing hoặc symbolication trên crash thật. Không bật command path trước các gate.
7. **Relay giữ phạm vi guest hiện hữu.**
   App Check, schema, payload bounds và limiter theo instance vẫn có; delivery
   từ chối redirect, timeout 10 giây và không ack khi Slack/network lỗi.
   App Check rejection trên service đã deploy, credential revocation, shared quotas,
   durable dedup và delivery thật chưa được chứng minh.

## Ranh giới rủi ro còn phải kiểm

| Vùng | Cơ chế trong source | Bằng chứng còn thiếu trước release |
|---|---|---|
| TLS/network — M5/M8 | EnvironmentRunner từ chối disableSsl; URI/HTTPS:443 policy; native XML/plist | Flags artifact, native provider/FX connectivity và transport thực |
| WebView — M4/M8 | HTTPS origin/port/path, bundled-document policy | Redirect/subresource/back thực; URL ebook hợp lệ theo yêu cầu sản phẩm |
| Credential/diagnostic — M1/M6 | Secret Slack phía server; debug logger guard; redaction/backoff tests | Thu hồi webhook cũ, artifact scan, native delivery và retention thực |
| Permission — M6/M8 | Đã bỏ broad shared-storage permissions | Merged manifest, picker/microphone/location/notification trên OS tối thiểu |
| Storage/backup — M9/M6 | Bảy encrypted boxes, OS-backed key, backup exclusions | Secure storage/file protection/restore/transfer thật |
| Authorization — M3/A01 | Owner Rules, immutable mailbox, server policy và revision | IAM/App Check deployed, staging và migration cohort được duyệt |
| Supply chain/binary — M2/M7 | Lockfiles, pinned Actions, strict signing, obfuscation/archive | Clean runner, signing identity, symbolication, secret custody và archive restore |

Chưa triển khai root/jailbreak detection; App Check không chứng minh mọi MASVS
resilience control. Đây là review có phạm vi, không phải chứng nhận OWASP hoặc
kết luận về Rules/flags đang deploy. Không truy vấn production trong đợt này.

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
| P1 — Quality gate | Sửa import/lint/fixture; analyzer và regression | Hoàn tất local |
| P2 — Build/signing/symbol | Unsigned PR, strict distribution, obfuscation, encrypted archive + CI custody | Hoàn tất local; chưa chạy build/upload |
| P3 — Backend mailbox | Trigger, transaction/revision/policy, Rules và real emulator trigger | Hoàn tất local; chưa deploy |
| P4 — Product integration | Pending/rejected, currency, deletion, loan/pair/cascade, session guards và DI | Hoàn tất local; regression mở rộng qua |
| P5 — Mobile boundary/QA | Storage/oracle, QA guard, TLS/WebView, reporter/adapter/server tests | Hoàn tất kiểm tra local; native gate còn mở |
| P6 — Candidate/evidence | Cập nhật tài liệu, runtime/flags, dry-run tổng hợp và checklist nghiệm thu | Hoàn tất hồ sơ local; nghiệm thu native/staging còn BLOCKED theo đầu vào bên dưới |

Phạm vi duyệt implementation không tự cấp quyền build/run/ADB, deploy staging/
production, migration dữ liệu thật, push qltc hoặc phân phối. Không chạy các việc đó
trong đợt này. Baseline false và command-enabled candidate phải có bằng chứng riêng.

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

1. Chốt commit ứng viên và SDK pointer, lockfile, flags, entrypoint, signing identity;
   working diff hiện tại chưa phải một revision phát hành bất biến.
2. Provision secret archive riêng, test restore/archive custody; không đọc secret
   vào evidence hoặc đưa vào dart-defines. Chưa thao tác secret remote trong đợt này.
3. Chạy Node 22 và clean-runner gate không phân phối; đo capacity/transaction timing.
4. Review dữ liệu migration tổng hợp. Reviewer hiện từ chối lịch sử reconciliation
   có chain chưa xác minh, tombstones, malformed/mixed currency và thiếu prior-undo
   evidence. ready-for-staging-review không phải quyền migrate account thật.
5. Cấp staging project + Rules/Functions/App Check/IAM được review và tài khoản thử;
   kiểm offline/retry, currency/deletion, old clients và hai thiết bị. Không reopen
   direct writes để rollback.
6. Chốt Android/iOS, OS, R0/R1/Q1 cùng signing identity và nơi lưu evidence theo
   [kế hoạch nghiệm thu bản ký](SIGNED_RELEASE_DATA_SAFETY_PLAN.md).
   Mỗi ca cần expected/actual và artifact hash. Thiếu đầu vào giữ gate BLOCKED.

Implementation local được bàn giao để review; chỉ đánh dấu nghiệm thu đạt sau khi
có bằng chứng native/staging tương ứng.
