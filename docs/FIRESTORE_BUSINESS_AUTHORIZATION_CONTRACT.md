# Financial authorization — approved contract

Status 27/12/2026: **D1–D5 và currency policy đã duyệt; implementation/test local
đã có; production cutover chưa thực hiện**. App `72e55cae` + working diff.
[Plan](FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md) ·
[Verification](FIRESTORE_BUSINESS_AUTHORIZATION_VERIFICATION.md) ·
[Current OWASP gate](OWASP_INDEPENDENT_VERIFICATION.md)

Tài liệu này giữ quyết định nghiệp vụ. Kết quả test, runtime và gate native/production rollout
thuộc báo cáo verification; không lấy milestone lịch sử làm bảo đảm hiện tại.

## Scope và rollout

Người dùng đã duyệt implementation local/emulator D1–D5, khóa tiền tệ sau đối soát
đầu và các phase implementation còn lại. Phê duyệt này không tự cấp quyền deploy
Rules/Functions, migrate account thật, push qltc, build native hay phân phối.

`ENABLE_FINANCIAL_COMMANDS` là build-time flag, mặc định false. Baseline tiếp tục
legacy sync; account có migration state bị Rules chặn direct financial writes
bất kể flag. Không dùng flag hoặc client checks làm quyền server. Flag không phải
Remote Config hay kill switch cho artifact đã cài.

Backend local hiện là Firestore mailbox trigger tương thích Dart; callable stub
ghi ok giả đã được bỏ. Server transaction kiểm policy rồi ghi effects, next
revision và terminal result cùng nhau. Metadata production hiện chỉ liệt kê relaySlack; chưa xác minh deployed Rules,
IAM hoặc App Check và chưa deploy financial backend.

## Các quyết định D1–D5

- **D1:** Không sửa/xóa giao dịch có ngày ở hoặc trước effective cutoff.
  Muốn sửa phải ghi bù ở kỳ mở hoặc undo hợp lệ rồi sửa.
- **D2:** Không tạo mới lùi ngày vào kỳ đã chốt. Edit phải kiểm ngày gốc đang lưu
  trên server và ngày đề xuất; không dời ngày để gia hạn quyền.
- **D3:** Undo chỉ bản đối soát mới nhất trong current eligible policy/cycle;
  chỉ bỏ đúng adjustments của bản đó và phục hồi previous cutoff/record chain.
  Đổi audit day mở scheduling window nhưng giữ cutoff tài chính cũ.
- **D4:** Mọi balance-affecting write dùng cùng revision boundary. Pending không
  phải cloud-confirmed. Conflict không được giải quyết bằng đồng hồ client hoặc
  tự phát lệnh mới; giữ đề xuất và yêu cầu xử lý rõ.
- **D5:** Migrated account không còn đường ghi trực tiếp cho old client. Cutover
  phải bảo toàn pending theo plan review; failure rollback dừng writes và giữ
  outbox, không mở lại direct financial writes.

Edit window giữ hành vi app: từ chối khi elapsed whole days của **ngày gốc**
vượt 30; 30 và sát 31 được phép, 31 bị từ chối. Future dates vẫn có thể được
nhập nếu không vi phạm cutoff. Weekly cycles dùng IANA time zone tài khoản,
không suy ra từ UTC date hoặc thời gian client gửi.

## Currency policy đã duyệt

Sau lần đối soát đầu, book currency bị khóa vĩnh viễn. Undo không xóa
hasEverReconciled. Currency khác chỉ dùng display conversion; không thay
transaction, opening balance, liability, budget hoặc reconciliation snapshot.
Biểu mẫu vẫn nhập và ghi theo book currency. Thiếu/stale rate phải báo không
quy đổi, không gắn ký hiệu mới cho số tiền cũ.

Trước close đầu, setCurrency cần xác nhận và usable server-verified rate,
whole-unit rounding, nonzero floor và giữ số dư hiển thị sau chuyển.
Client không gửi rate để cấp quyền đổi sổ. Source local hiện cung cấp display
comparison trong picker sau lock; không chuyển mọi màn hình sang display currency.

Migration phải xác minh prior-undo/history evidence. Ledger hiện rỗng không
chứng minh account chưa từng close. Historical reconciliation chain mơ hồ phải
dừng để review, không tạo previous cutoff giả.

## Trust boundary và request

UID lấy từ verified auth/owner-protected path. Account ID trong payload không
được cấp quyền. Deletion expectedUid chỉ đối chiếu với verified UID để chặn
race đổi account. Schema, amounts, dates, ownership, references và tombstones do
server kiểm; không có arbitrary document path/patch.

Operation ID ổn định theo UID; expectedRevision và request được lưu durable trước
transmission. Client không sửa/xóa mailbox request hoặc ghi result/state.
Retry sau unknown commit dùng ID cũ. Terminal result không thể thành accepted
trước effects. Server redelivery không ghi thêm revision/effects.

Local confirmed ledger tách pending/rejected proposal. Rejection khôi phục confirmed
balances, vẫn giữ proposal. Một local edit mới hơn không bị response cũ ghi đè.
Người dùng phải xác nhận khi bỏ proposal; logout giữ discard policy đã duyệt.
Guest → login vẫn bỏ dữ liệu guest, không import.

New loan và initial disbursement cùng command transaction; repayment không vượt
issued principal. Transfer/investment cần đủ hai vế. Wallet/loan archive giữ
tham chiếu closed history và xử lý cả các vế mở liên kết. Không gộp Borrow/Lend
controllers hoặc đưa app-specific logic vào SDK.

Account deletion là luồng riêng, không bị cutoff chặn: confirm → recent re-auth →
server data cleanup → native Auth deletion → local cleanup. Cancel re-auth không
được xóa dữ liệu. Marker deleting tối thiểu hỗ trợ interrupted retry; Auth-delete
trigger dọn marker sau Auth deletion. Native provider/cancellation cần bản ký.

## Điều kiện activation

Local prototype phải qua policy, Rules âm/dương, actual Functions/Auth trigger,
Dart persistence/session và UI regression. Node 22.24.0 parity đã qua. Dự án chỉ
có debug local và production/release, không có UAT/staging độc lập. Representative
capacity, deployed App Check/IAM/Rules, snapshot/restore, signed Android/iOS,
old-client/two-device và migration fixtures cần evidence riêng trước cutover.
Lượt được duyệt gồm CI/secret, commit/push và build/phân phối qua CI/CD với flag
false; không deploy financial backend, migrate hoặc thay dữ liệu production.

Candidate bounds có fail-closed oversize tests, chưa phải benchmark production.
Non-financial profile writes không được đổi cutoff, effective currency, audit
policy hoặc paid entitlement. Có kết quả local không đồng nghĩa đã deploy hoặc
nghiệm thu OWASP.
