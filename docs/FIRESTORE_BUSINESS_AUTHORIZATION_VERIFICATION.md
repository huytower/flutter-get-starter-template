# Financial commands — bằng chứng kiểm chứng hiện tại

Nguồn chuẩn về trạng thái tổng thể là [báo cáo OWASP](OWASP_INDEPENDENT_VERIFICATION.md).
Tài liệu này giữ bằng chứng chuyên biệt cho
[contract](FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md) và
[runbook tái lập](../security/firebase/README.md).

## Checkpoint 27/12/2026

App `72e55cae` + diff local, SDK `b063fbf3` main. Backend callable stub cũ đã
được thay bằng mailbox document trigger. Đây là implementation mới được kiểm
lại, không tái sử dụng số 29 tests từ milestone 21/12 như bằng chứng hiện tại.
Baseline command flag vẫn false. Chưa deploy financial backend, migrate account
thật hoặc phát hành command-enabled artifact. Các lượt phát hành baseline qua
CI/CD được ghi tại [OWASP verification](OWASP_INDEPENDENT_VERIFICATION.md).

Backend: **31 tests qua, 0 fail, 0 skip**, chạy trên Standard Firestore,
Functions và Auth emulator của `demo-mobile-ownership`. Đã chạy lại trên
**Node 22.24.0** và emulator xác nhận node@22; lượt cũ dùng Node 24.15.0.
Dự án chỉ có debug local + production/release, không có staging độc lập.

| Trường hợp | Assertion đã chạy |
|---|---|
| Cross UID / sửa request, result, state / direct ledger write | Rules từ chối |
| Request qua client SDK | Trigger thật sinh effects + accepted revision |
| Trigger redelivery / unknown response | Server không ghi thêm revision/effects; Dart giữ ID durable |
| Hai command cùng revision | Chỉ một accepted; command kia revision-conflict |
| Close so với edit; double undo | Trigger thật tuân chung revision boundary |
| Closed/backdated/stored original date | Rejection không đổi ledger; biên 30 / sát 31 / 31 ngày |
| Transfer/investment pairs | Thiếu vế hoặc sai liên kết bị từ chối |
| Reconciliation/undo | Totals do server tính, previous cutoff, current cycle, permanent currency lock |
| Currency | Server rational rates, freshness, whole units, không đổi từng phần |
| Loan/create/repay/cascade | Loan + initial disbursement nguyên tử; overpayment và oversized cascade bị từ chối |
| Malformed nested payload | Terminal rejection thay vì poisoned trigger retry |
| Account deletion | Fence, cleanup cả closed history/profile, interrupted retry và real Auth-delete trigger |
| Migration dry-run | Chỉ đọc; thiếu prior-undo evidence hoặc chain mơ hồ bị chặn |

Dart tests dùng network doubles cho orchestration và Hive thật cho projection/capture.
Chúng kiểm durable outbox, pending/rejection, restoration, newer local edits, session
cancellation, currency queue và server deletion acknowledgement. UI matrix kiểm
pending/rejected trên CcReferenceWindows; xem số chạy cuối ở báo cáo OWASP.
Chúng không chứng minh native Firestore persistence trên Android/iOS.

```powershell
# security/firebase
firebase.cmd emulators:exec --only auth,firestore,functions --project demo-mobile-ownership "npm.cmd test"
node review_migration.mjs fixtures/empty_ledger.json

# modules/domain_features
flutter test test/features/firestore test/features/profile/financial_command_status_card_test.dart
```

## Giới hạn và điều kiện trước activation

- Rules là prototype đã kiểm local, không phải chứng nhận production.
- Giới hạn candidate: request 64 KiB; ledger 5.000 records/4 MiB JSON; effects
  200 documents/512 KiB JSON. Oversize fail trước partial commit; chưa benchmark
  throughput/latency production; cần đo tổng hợp local và canary được duyệt riêng.
- Scheduled FX refresh có tests với provider double; không gọi provider thật.
  Cần review scheduler/IAM; rate seeding/provider connectivity production chỉ
  kiểm sau phê duyệt riêng.
- Data deletion callable có Auth/App Check/recent-login guard; cancellation và
  native reauthentication/provider revocation vẫn cần bản ký.
- Dry-run không migrate cloud. Lịch sử reconciliation/tombstone chưa có chain
  được xác minh dừng để review, không suy ra chưa từng close từ ledger rỗng.
- Node 22 parity đã qua. Trước cutover còn cần config/IAM/Rules review, UID thử,
  UI/native offline/retry/two-device/old-client, snapshot/restore và deployment
  authorization riêng. Không yêu cầu một staging chưa tồn tại. Failure rollback không mở lại
  direct owner writes.

Milestone 21/12 còn trong Git history. Các số test cũ không cộng vào checkpoint này.
