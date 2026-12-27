# Kế hoạch bổ sung — bảo vệ nghiệp vụ tài chính trên server

Trạng thái: **D1–D5 đã duyệt; implementation mailbox/policy/UI local đã có;
activation còn chờ production rollout được duyệt và nghiệm thu native**.
Đối chiếu 27/12/2026 tại app `72e55cae`; code hiện tại là nguồn chuẩn về hành vi.

Backend hiện là mailbox document trigger với transaction/revision/policy và
terminal result tương thích Dart. Có 31 tests mới qua trên demo Firestore/Functions/Auth
emulator; không tái sử dụng số 29 ca lịch sử. Pending/rejected UI, currency command,
server account deletion và migration reviewer read-only đã có local.
`ENABLE_FINANCIAL_COMMANDS` mặc định false; flag compile-time không phải quyền server.
Lượt mới chỉ đọc metadata Functions production: hiện liệt kê relaySlack, chưa có
financial Functions mới. Không đọc dữ liệu tài khoản hoặc deploy trong đợt này.

Các mục tiêu nghiệp vụ, acceptance và sequence phía dưới vẫn giữ nguyên yêu cầu
đã duyệt; chúng không mô tả đầy đủ implementation hiện tại.
Xem [bằng chứng hiện tại và lịch sử](FIRESTORE_BUSINESS_AUTHORIZATION_VERIFICATION.md),
[contract](FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md) và
[runbook backend](../security/firebase/README.md).
Đây là phần triển khai chuyên biệt cho mục server authorization trong
[báo cáo OWASP hiện tại](OWASP_INDEPENDENT_VERIFICATION.md).
Deploy hạ tầng/Rules/API, migration dữ liệu thật và push phát hành cần phạm vi riêng.

## 1. Bằng chứng và giới hạn hiện tại

- [Candidate rules](../security/firebase/firestore.rules) kiểm tra UID. Với tài khoản legacy
  chưa có financialState/ledger, owner còn quyền ghi/xóa tài chính và bị hạn chế thay
  hasPaidVip ở profile/settings. Khi state tồn tại, direct financial/settings/deletion writes
  bị chặn; owner được tạo command bất biến, còn state/result chỉ server ghi. Rules không
  tự thực thi kỳ khóa, tuổi giao dịch hay toàn vẹn liên kết. Production chưa được kiểm lại.
- [Upload hiện tại](../modules/domain_features/lib/features/firestore/financial_sync_upload.dart)
  đẩy pending deletes, wallets, transactions rồi reconciliations qua các bước riêng.
  Một nhóm transaction có thể được ghi nguyên tử, nhưng toàn bộ nghiệp vụ đối soát/undo
  dùng legacy path khi flag false. Với migrated command path, processor commit
  effects, revision và terminal result trong một transaction.
- [Transaction model](../modules/domain_features/lib/features/transaction/data/models/transaction_model.dart)
  và [reconciliation model](../modules/domain_features/lib/features/reconciliation/data/models/reconciliation_model.dart)
  đang serialize ngày nghiệp vụ thành chuỗi ISO. Không so sánh chuỗi ngày tùy ý để quyết định quyền.
- Ảnh 11.JPG là tên GitHub Secrets; ảnh 12.JPG là Variables.
  Sự hiện diện của `API_URL`, Firebase credentials hay VIP flag không chứng minh có API nghiệp vụ,
  cấu hình production đang dùng, hoặc quyền server đã được thực thi. Không cần đọc giá trị secrets cho kế hoạch.
- Báo cáo [independent verification](OWASP_INDEPENDENT_VERIFICATION.md) ghi nhận khoảng trống này.
  Các kết quả kiểm thử trước đó không phải bằng chứng nghiệm thu cho thiết kế mới.

Yêu cầu phải dùng khi triển khai:
[transactions](business_requirements/transactions.md),
[reconciliation](business_requirements/reconciliation.md),
[wallets/investments/debt](business_requirements/wallets-investments-debt.md),
[app architecture/sync](business_requirements/app-architecture.md),
[accounts/privacy](business_requirements/accounts-privacy.md),
[access levels](business_requirements/access-levels.md) và
[application security](business_requirements/application-security.md).
Đọc lại acceptance, sequence và mã nguồn của từng workflow trước khi sửa.

## 2. Phương án đã được duyệt

**Dùng API nghiệp vụ cho mọi thao tác có thể làm đổi sổ tài chính của tài khoản đăng nhập;
Firestore Rules giữ quyền đọc theo UID và chặn client ghi trực tiếp vào dữ liệu do API quản lý.**

Ưu tiên một backend Firebase Functions nhỏ, cùng dự án Firebase nếu hạ tầng phù hợp.
Các command dưới đây là contract đã duyệt, được hiện thực trong mailbox processor
local. Đối chiếu verification để biết phần nào đã test và gate production rollout còn mở; dự án không có UAT/staging độc lập.
Không giả định `API_URL` trong ảnh là backend này.

Lý do: khóa kỳ cần nguồn trạng thái đáng tin cậy; đối soát còn phải tính số dư,
sinh phiếu điều chỉnh, lưu snapshot và hỗ trợ undo. Chỉ thêm điều kiện vào
`transactions` nhưng vẫn cho client tự sửa/xóa reconciliation sẽ để lại đường vòng.

Rules-only có thể phù hợp với cặp tài liệu đã biết trước qua `getAfter()`, nhưng cần schema
và trạng thái kỳ được bảo vệ. Rules có giới hạn số lần đọc tài liệu và không thay thế một bộ
xử lý đối soát nhiều ví. Không chọn rules-only làm cam kết giải quyết toàn bộ phạm vi này.

Server SDK bỏ qua Rules, vì vậy API phải tự xác thực UID, kiểm tra nghiệp vụ, giới hạn quyền IAM
và có tests; App Check chỉ bổ sung bảo vệ nguồn request, không thay thế các kiểm tra đó.

## 3. Quyết định nghiệp vụ đã phê duyệt

| Quyết định | Đề xuất cụ thể | Tác động so với hiện tại |
|---|---|---|
| D1 — giao dịch đã chốt | Không update/soft-delete/hard-delete giao dịch có ngày ở hoặc trước mốc đối soát hiệu lực. Muốn sửa: thêm giao dịch bù ở kỳ mở, ghi lý do; hoặc undo hợp lệ rồi sửa. | Đưa khóa đang có ở client lên server; không mở quyền sửa lịch sử bằng API. |
| D2 — tạo mới lùi ngày | Từ chối tạo mới vào kỳ đã chốt; hướng dẫn ghi bù trong kỳ mở. Kiểm tra cả ngày cũ và ngày mới khi sửa để không dịch giao dịch qua ranh giới khóa. | **Thay đổi nghiệp vụ**: transactions.md hiện cho tạo lùi ngày vào kỳ đã chốt rồi khóa ngay. Đề xuất mới tránh làm đổi số dư lịch sử đã xác nhận. Nhập lịch sử khi migration là luồng riêng. |
| D3 — undo | Chỉ undo bản đối soát mới nhất, trong chu kỳ còn cho phép undo; xóa/đánh dấu hủy đúng phiếu điều chỉnh do bản đó sinh, đưa mốc khóa về bản hiệu lực trước. Đổi ngày kiểm toán mở quyền đối soát chu kỳ mới nhưng không tự mở khóa lịch sử. | reconciliation.md giới hạn undo trong chu kỳ; transactions.md lại mô tả mất streak nếu undo qua chu kỳ. Cần đồng bộ hai tài liệu theo lựa chọn này trước khi code. |
| D4 — đồng bộ tài chính | Offline vẫn lưu cục bộ và hiện chờ đồng bộ. Server xác nhận mới thành dữ liệu cloud chính thức. Xung đột dùng revision và yêu cầu giải quyết; không dùng đồng hồ client để ghi đè sổ đã chốt. | **Thay đổi hợp đồng sync** cho tài chính: datetime conflict resolution hiện tại không còn quyết định quyền ghi. Các collection ngoài phạm vi giữ chính sách hiện có. |
| D5 — tương thích | Client cũ có thể đọc dữ liệu tương thích, nhưng không được giữ đường ghi bỏ qua kiểm tra mới. Cutover chỉ sau khi có bản app mới và phương án giữ pending cũ. | Client cũ sẽ không sync ghi được sau cutover; cần thông báo/cập nhật phiên bản, không xóa pending. |

Người dùng đã duyệt D1–D5, bao gồm backend mới và các tác động được nêu.
Các hành vi được duyệt là mục tiêu triển khai; chưa phải mô tả hành vi đã chạy.
Các quyết định về kỳ dùng lịch/múi giờ tài khoản được lưu trên server; thời gian nhận request dùng
đồng hồ server. Không dùng tháng 11 trong ví dụ để thay thế nghiệp vụ đối soát **theo tuần** đang có.

### Quyết định bổ sung về tiền tệ đã duyệt

Người dùng chọn **khóa tiền tệ sổ sau đối soát đầu tiên; tiền tệ khác chỉ dùng quy đổi hiển thị**.
Server lưu vĩnh viễn trạng thái sổ đã từng được đối soát và tiền tệ gốc.
Undo bản đối soát đầu tiên không mở lại quyền đổi tiền tệ sổ.
Trước đối soát đầu tiên, giữ luồng đổi tiền tệ có xác nhận và kiểm tra tỷ giá;
sau đó không chuyển đổi số tiền lưu, số dư mở đầu hay snapshot cũ.
Chọn tiền tệ hiển thị không thay đổi đơn vị tiền của biểu mẫu nhập và không tạo financial writes.
Mất tỷ giá phải báo không có quy đổi, không hiển thị số tiền gốc dưới ký hiệu tiền tệ khác.
Legacy đã có lịch sử đối soát phải được backfill khóa bằng migration được kiểm tra.

## 4. Hợp đồng và điều kiện thực thi

### Các command cần hỗ trợ

- Tạo/sửa/soft-delete một giao dịch đơn; tạo giao dịch bù với lý do.
- Tạo/xóa chuyển ví; không hỗ trợ sửa transfer theo yêu cầu hiện tại.
- Tạo/sửa/xóa góp vốn hai vế; thu hồi/lợi nhuận đầu tư; borrow/lend/repay/collect.
- Xác nhận/undo đối soát, đổi ngày kiểm toán có revision.
- Tạo/sửa/xóa ví và khoản vay khi ảnh hưởng liên kết hoặc số dư mở đầu.
  Xóa vị thế đầu tư phải giữ giao dịch đã chốt; không xóa ví làm lịch sử mất tham chiếu.
- Xóa tài khoản theo workflow riêng, được xác thực lại và chỉ giới hạn tài khoản đó;
  không chặn nhầm quyền xóa dữ liệu cá nhân bởi khóa kỳ.

Không để đường ghi trực tiếp vào ví, loans, reconciliations, parent user hoặc pending deletions
có thể bỏ qua invariant. Categories/budgets/settings có thể giữ client writes với allowlist,
nhưng các trường như audit day, tiền tệ sổ và trạng thái khóa thuộc server nếu chúng ảnh hưởng kiểm tra.

### Kiểm tra chung tại server

1. Lấy UID từ token đã xác thực, không từ payload; mọi tham chiếu phải cùng UID và tồn tại hợp lệ.
2. Kiểm tra schema, trường được phép, kiểu, độ dài, số nguyên tiền và giới hạn theo từng loại.
   Ngày phải parse hợp lệ và chuẩn hóa; không âm thầm đổi ngày lỗi thành hôm nay.
3. Quy tắc 30 ngày dựa trên ngày **cũ đang lưu trên server**, không ngày mới client gửi để gia hạn.
   Đọc use cases để chốt biên đúng 30 ngày và giao dịch tương lai theo nghiệp vụ hiện hành.
   Không tự áp 30 ngày cho các loại xóa nếu yêu cầu/code không quy định như vậy.
4. Không sửa type/link/ID để biến bản ghi đã khóa thành giao dịch mới; không hồi sinh tombstone
   hoặc ghi đè cùng ID qua create. Tách metadata kỹ thuật với trường nghiệp vụ.
5. Với mỗi command: `operationId`, `schemaVersion`, `expectedRevision`.
   Retry cùng ID/cùng payload trả lại kết quả cũ; cùng ID/khác payload bị từ chối.
   Phạm vi idempotency theo UID, lưu bền qua restart và retry không rõ kết quả.
6. Mọi command đổi sổ phải đọc và cập nhật cùng trạng thái revision theo UID trong transaction.
   Việc đóng kỳ và ghi giao dịch phải tranh chấp trên cùng trạng thái này để loại race:
   thiết bị B không ghi thêm vào tập dữ liệu mà A vừa chốt dựa trên số dư cũ.
7. Server tính book balance từ dữ liệu được xác nhận, không tin tổng do client gửi.
   Chỉ actual balance là dữ liệu người dùng khai; kiểm tra sai số và sinh adjustment tại server.
   Một chu kỳ chỉ có một bản hiệu lực; ngày/cycle/adjustment IDs/mốc khóa không do client tự cấp.
8. Xác nhận/undo phải commit snapshot, adjustments, trạng thái kỳ và kết quả operation cùng nhau.
   Nếu sổ vượt giới hạn transaction, dừng và thiết kế job đóng kỳ có trạng thái freeze/recovery,
   không chia batch tùy tiện rồi báo thành công khi chỉ ghi một phần.

### Giao dịch liên kết

Server tạo đủ vế và ID liên kết; cập nhật/xóa phải xét khóa của toàn bộ nhóm.
Kiểm tra khác ví, đúng loại ví, đúng chiều và đúng liên kết đầu tư/khoản vay.
Cùng tiền tệ phải cân số tiền; khác tiền tệ áp dụng tỷ giá/quy tắc làm tròn đã chốt trong nghiệp vụ,
không bắt hai số nguyên bằng nhau và không nhận hai số tiền tùy ý không có quan hệ chuyển đổi.
Không lưu dư nợ như nguồn sự thật mới; tiếp tục suy ra từ giao dịch như yêu cầu hiện tại.

## 5. Offline, pending bị từ chối và nâng cấp dữ liệu

- Guest tiếp tục dùng local. Khi đăng nhập, bỏ dữ liệu guest theo yêu cầu hiện hành;
  không nhập lên cloud và không thêm tính năng guest import trong đợt này.
  Chuyển lịch sử tài khoản đã tồn tại sang contract mới là migration riêng.
- Outbox lưu command và nhóm liên kết bền vững. Phân biệt pending, accepted, rejected/conflict;
  giữ `operationId` qua mất mạng, app bị đóng và server commit nhưng client chưa nhận phản hồi.
- Lỗi tạm thời retry có giới hạn/backoff; lỗi nghiệp vụ dừng retry tự động.
  Giữ đề xuất bị từ chối để người dùng xem và chuyển thành bản bù khi họ chọn;
  không tự thêm giao dịch bù, tự đổi ngày hoặc xóa nội dung người dùng.
- Duy trì bản server-confirmed riêng với thay đổi chưa được chấp nhận.
  Khi bị từ chối, phục hồi phần số dư đã xác nhận, hiển thị thay đổi cần xử lý,
  tính lại Report và các vế liên quan; không hiển thị bản bị từ chối như đã sync.
- Đối soát/undo offline của tài khoản đăng nhập chỉ là yêu cầu chờ;
  chặn phụ thuộc không an toàn và không báo kỳ đã chốt trên cloud trước phản hồi server.
  UI trạng thái/lỗi dùng localization, theme và các thành phần sẵn có.
- Giữ session guards/logout cleanup đã duyệt: outbox của A không chạy trong B;
  logout vẫn theo chính sách discard được chấp thuận, không mở rộng sang giữ dữ liệu A.

Migration phải có dry-run report: schema/ngày lỗi, cặp thiếu, orphan, reconciliation/adjustment
không khớp và pending deletes. Không tự sửa/xóa lịch sử tài chính.
Chuẩn hóa ID, thời gian và lập baseline từ snapshot nhất quán; ghi revision ban đầu bằng tác vụ quản trị
có audit. Dữ liệu cũ không hợp lệ được giữ để xử lý, không được lặng lẽ coi là hợp lệ.
Baseline xác nhận tính nhất quán khi chuyển đổi, không chứng minh dữ liệu quá khứ chưa từng bị sửa.

## 6. Các bước triển khai sau khi duyệt
### Cách dùng cờ rollout

`ENABLE_FINANCIAL_COMMANDS` là cờ **build-time** đọc từ `--dart-define`:

- `false` (mặc định): app tiếp tục dùng financial sync cũ; người dùng không bị chuyển sang command backend.
- `true`: app chọn outbox/command path. Đây chỉ là lựa chọn luồng trong app, không phải kiểm tra quyền và không thể thay Rules/API.

Không bật cờ trước khi API/Functions và Rules đã sẵn sàng. Dự án chỉ có debug local và production/release qua CI/CD. Trình tự hiện tại: Node 22 + demo emulator + dry-run tổng hợp; review config/IAM/Rules và kế hoạch restore production; sau phê duyệt riêng mới deploy backend với flag `false`, kiểm canary trên các UID thử đã duyệt và bản app tương thích; cuối cùng mới duyệt migration cohort và artifact command-enabled. Không dùng production làm emulator hoặc tự migrate account thật. Nếu lỗi, dừng financial writes và giữ outbox; không mở lại direct owner writes.

Vì là cờ compile-time, đổi giá trị cần tạo artifact mới; Remote Config không thể đổi an toàn behavior của app đã cài. Server vẫn phải enforce quyền ngay cả khi client bị sửa.


| Bước | Đầu ra review được | Điều kiện hoàn tất |
|---|---|---|
| A. Chốt contract và baseline | Đồng bộ yêu cầu D1–D5; payload/error codes, schema migration, file map và fixtures | Có test cases cho biên thời gian, undo, FX, xóa tài khoản và client cũ. Xác nhận project/region/backend runtime thực tế trước triển khai hạ tầng. |
| B. Server + rules candidate | API validator, transaction/idempotency, khóa revision; rules đóng các đường ghi trực tiếp | Backend/rules tests pass trên demo emulator, kể cả gọi SDK trực tiếp và server SDK. |
| C. Flutter sync và UI | Outbox/accepted/rejected; adapter vào repositories/use cases hiện có; lỗi có thể xử lý | Offline/restart/session/pair regressions và package analyzers pass; DI gen cho package có annotation đổi. |
| D. Migration và production canary được duyệt | Dry-run tổng hợp, bản app tương thích, snapshot/restore và UID thử riêng | Không mất pending; không orphan; hai thiết bị/client cũ được kiểm sau ủy quyền riêng. Không có staging độc lập. |
| E. Cutover có kiểm soát | Runbook, revision app/backend/rules, kiểm tra sau deploy, phương án dừng ghi | Người dùng duyệt deployment riêng sau khi xem kết quả D; không coi local tests là production acceptance. |

Phạm vi mã nguồn dự kiến: `security/firebase/`, backend mới (đường dẫn chốt ở A),
`modules/domain_features` (transaction/reconciliation/wallet/liability/firestore/core sync),
`modules/app_config` nếu cần lưu outbox có migration, `modules/message` cho thông báo,
và `modules/bridge`/App Shell chỉ khi wiring cần đổi.
Giữ constructor injection, hợp đồng package, Result/CcFailure và giới hạn file.
Không đưa logic app vào SDK dùng chung; không đổi submodule trong đợt này.
Tests dựng class với fakes; không lấy getIt trong services.

## 7. Acceptance bắt buộc

| Nhóm | Kiểm tra đạt |
|---|---|
| Quyền | A không đọc/ghi B; chưa đăng nhập bị từ chối; client không tự cấp/sửa/xóa entitlement để có VIP; API không tin UID hoặc cờ khóa trong payload. |
| Kỳ chốt | Khoản cà phê 50.000 đã chốt không thể sửa thành 500.000 qua SDK trực tiếp hay API; đổi ngày/ID/link, hard-delete hoặc xóa snapshot không lách được. Giao dịch bù kỳ mở hợp lệ thành công. |
| Biên ngày | Trước/bằng/sau cutoff, đúng biên 30 ngày, ngày tương lai hợp lệ, múi giờ, đồng hồ client sai, đổi audit day và đầu chu kỳ đều có expected result. |
| Liên kết | Thiếu một vế, sai loại/tiền tệ/tỷ giá, cùng ví, orphan, sửa/xóa chỉ một vế bị từ chối; thao tác hợp lệ commit đủ vế, lỗi không để lại nửa giao dịch. |
| Đối soát | Hai thiết bị cùng chốt chỉ một bản hiệu lực; write-vs-close/undo có kết quả xác định; không tin book total từ client; undo chỉ tác động đúng adjustments. |
| Offline | B offline sửa, A online chốt, B reconnect: không ghi đè kỳ; lỗi được giữ và giải thích. Retry sau timeout/restart không nhân đôi; accepted và pending không bị trộn. |
| Legacy/migration | Client cũ không còn quyền ghi trực tiếp sau cutover; legacy ISO/schema/pairs sai không bị mất; pending cũ có đường xử lý; đăng nhập vẫn bỏ dữ liệu guest theo chính sách hiện hành. |
| Dòng phụ | Sửa số dư mở đầu/xóa ví/loans/currency không phá lịch sử; xóa tài khoản vẫn xóa đúng dữ liệu; logout A/login B không gửi lại outbox A. |
| Quy mô | Sổ lớn, nhiều ví, payload lớn, contention và giới hạn Firestore: trả lỗi rõ hoặc xử lý nguyên tử; không thành công một phần. |
| Flutter | Affected analyze/tests/DI generation; UI trạng thái và lỗi kiểm tra Standard/Pop, bản dịch, large text và CcReferenceWindows. Android/iOS trên UID thử production chỉ chạy sau phê duyệt riêng; debug mode không cách ly Firebase. |

Lệnh tests cụ thể được chốt theo package/backend ở A. Emulator chỉ dùng demo project.
Không chạy build/run/ADB, không gọi production hoặc deploy trong bước lập kế hoạch này.

## 8. Triển khai và phục hồi

Triển khai API tương thích trước, phát hành app hỗ trợ contract, drain/giải quyết pending cũ,
dry-run migration rồi mới khóa direct writes. Giai đoạn còn mở direct writes vẫn có khoảng trống,
phải ghi rõ và rút ngắn; cờ “minimum client version” tự khai không phải kiểm soát quyền.
Khi chụp baseline/cutover cần cửa sổ dừng ghi hoặc cơ chế fence để client cũ không đổi dữ liệu giữa chừng.

Sau cutover kiểm tra đọc UID, thao tác hợp lệ, từ chối closed-period và số dư.
Nếu lỗi: dừng ghi tài chính/giữ outbox và phục hồi backend tương thích; không rollback bằng mở lại
owner-write rules. Snapshot phục hồi dữ liệu phải xét các ghi mới đã được xác nhận, không ghi đè hàng loạt.
Đo quy mô trên emulator bằng dữ liệu tổng hợp trước. Đo production contention/chi phí chỉ trong canary được duyệt, với ngưỡng dừng rõ; chưa thực hiện ở lượt này.

## 9. Sequence đề xuất

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant App as Flutter / Hive outbox
    participant API as API nghiệp vụ
    participant DB as Firestore
    U->>App: Lưu / sửa / đối soát
    App->>App: Lưu command bền vững, hiện chờ
    App->>DB: Authenticated SDK tạo mailbox request bất biến
    DB->>DB: Rules kiểm owner và quyền tạo command
    DB-->>API: Document-created trigger, UID và operationId từ path
    API->>DB: Transaction đọc request, revision, kỳ và các liên kết
    API->>API: Kiểm schema và quyền nghiệp vụ
    alt Hợp lệ
        API->>DB: Commit cả nhóm + revision + kết quả operation
        DB-->>App: App đọc terminal accepted và snapshot confirmed
        App->>App: Cập nhật bản confirmed và Report
    else Kỳ đã chốt hoặc revision cũ
        API->>DB: Ghi terminal rejection, không đổi ledger
        DB-->>App: App đọc rejection / conflict có mã lỗi
        App->>App: Giữ đề xuất, phục hồi số liệu confirmed
        App-->>U: Giải thích và cho chọn xử lý
    end
    Note over App,API: Mất phản hồi: retry cùng operationId, không tạo thêm giao dịch
```

## 10. Tài liệu nền tảng

- [Firebase — conditions / getAfter](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Firebase — Rules structure, giới hạn và server SDK](https://firebase.google.com/docs/firestore/security/rules-structure)
- [Firebase — transactions và batched writes](https://firebase.google.com/docs/firestore/manage-data/transactions)

Các tài liệu này hỗ trợ lựa chọn kỹ thuật, không chứng minh hệ thống hiện tại đã đáp ứng kế hoạch.
