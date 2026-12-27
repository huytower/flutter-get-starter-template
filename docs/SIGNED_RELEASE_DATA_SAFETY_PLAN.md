# Kế hoạch kiểm thử an toàn dữ liệu bằng bản release đã ký

Đề xuất gốc: 22/12/2026. Checkpoint mới: 27/12/2026, app `72e55cae`, SDK `b063fbf3`.
Chỉ có debug local + production/release CI/CD, không có UAT/staging độc lập.
Debug dùng Firebase production không phải backend cách ly; test phá hủy chỉ dùng emulator/fixture riêng.
Trạng thái: **nghiệm thu native chưa thực hiện; harness/checkpoint và retry storage đã có code**.
Code hiện tại là nguồn chuẩn; sự hiện diện của code không tự xác nhận lịch sử phê duyệt
plan, thiết bị, ngưỡng đề nghị hoặc quyền build/run/deploy.

Trước khi bắt đầu nghiệm thu D3, hoàn tất các gate local của
[lộ trình implementation P1–P6](OWASP_INDEPENDENT_VERIFICATION.md#implementation-phases).
Lộ trình đó quản lý thứ tự sửa code; tài liệu này quản lý artifact, thiết bị,
fixture và expected/actual của nghiệm thu native. Chưa hoàn tất implementation
hoặc chưa có đầu vào/ủy quyền thao tác thì giữ D3 ở trạng thái BLOCKED.

Mục tiêu: đóng khoảng trống “Native acceptance remains open” bằng bằng chứng
trên Android/iOS thật. Tài liệu này chưa phải kết quả kiểm thử, chứng nhận
OWASP hoặc quyền phát hành.

## 1. Phạm vi plan và tình trạng triển khai

Danh sách D0–D4 là phạm vi của đề xuất gốc. Current source đã có observer/checkpoint,
entry point QA riêng, phân loại lỗi và retry storage-only tuần tự. Các mô tả triển khai
bên dưới là thiết kế/tiêu chí để đối chiếu code hiện có, không phải tất cả đều chưa làm.
D3 và nghiệm thu artifact cuối vẫn mở; không suy ra đã chạy thiết bị từ Dart tests.

- D0: chốt artifact, thiết bị và dữ liệu tổng hợp có expected để đối chiếu.
- D1: bổ sung fixture/harness Dart và checkpoint migration phục vụ QA.
- D2: phân loại lỗi storage, bổ sung đường thử lại an toàn bằng UI hiện có.
- D3: chạy sáu nhóm tình huống trên thiết bị bằng bản ký; ghi kết quả từng ca.
- D4: sửa lỗi được chứng minh trong chính sách hiện hữu, regression và nghiệm
  thu lại artifact cuối. Thay đổi chính sách dữ liệu phải trình duyệt riêng.

Duyệt plan ban đầu cho phép triển khai local D0–D2 và kiểm tra tĩnh/Dart test.
Yêu cầu mới ngày 27/12 cho phép commit/push qltc và build/phân phối qua CI/CD để
sửa pipeline. D3 được SKIPPED trong lượt sửa CI/CD và vẫn chưa được nghiệm thu.
Native build/run local, ADB, cài/kill app và restore chưa được giao trong lượt này.
Không deploy Rules/Functions, migrate dữ liệu thật hoặc bật command path.

## 2. Căn cứ đã đối chiếu

Mốc source hiện tại: app `72e55cae`, SDK `b063fbf3`. Mốc `1d840eea` trong review cũ
là lịch sử. Review 27/12 chạy 39 app_config test và 5 App Shell test được chọn qua;
root analyzer ở mốc trước P1 có 23 issues và đã được sửa trong P1.
Kết quả implementation P1–P6 mới được duy trì tại review độc lập; CI archive
custody đã được nối local sau phê duyệt mới. Chưa bắt đầu nghiệm thu native.
Mỗi lần chạy phải ghi SHA thực tế; kết quả không tự áp dụng sang revision mới.

CI/CD #206 đã phát hành candidate `bf2ec079`, SDK `b063fbf3`, command flag false:
Android build 231 lên Play Alpha; iOS build 155 được ký và upload TestFlight.
Build/upload và encrypted symbol artifacts được ghi tại
[OWASP verification](OWASP_INDEPENDENT_VERIFICATION.md). Các kết quả CI này không
thay thế D3: chưa chạy ca storage/backup/restore trên thiết bị.

- [Yêu cầu bảo mật](business_requirements/application-security.md).
- [Chính sách tài khoản/khôi phục](business_requirements/accounts-privacy.md).
- [Chính sách dữ liệu và phục hồi đã duyệt](business_requirements/application-security.md).
- [Review độc lập, finding 3](OWASP_INDEPENDENT_VERIFICATION.md).
- [Migration](../modules/app_config/lib/data/datasources/local/box/hive_encryption_migration.dart).
- [Key store](../modules/app_config/lib/data/datasources/local/box/hive_key_store.dart).
- [Box opener](../modules/app_config/lib/data/datasources/local/box/prj_hive_opener.dart).
- [Bootstrap](../lib/main.dart) và [iOS protection](../ios/Runner/AppDelegate.swift).
- Android [backup rules](../android/app/src/main/res/xml/backup_rules.xml) và
  [extraction rules](../android/app/src/main/res/xml/data_extraction_rules.xml).

Migration chạy trước reader/writer bình thường, với bảy box: application,
wallet, category, transaction, budget, reconciliation, loan. Trạng thái hiện
có: preparing → committed → done. Bản mã hóa tạm được flush, mở lại và so
sánh bằng adapter trước khi committed; sau đó hoàn tất swap và dọn backup.

Khóa iOS dùng first_unlock_this_device; Documents dùng completeUnlessOpen.
Android allowBackup=true đi cùng hai bộ rules loại trừ dữ liệu nhạy cảm.
Đọc source/XML chưa chứng minh artifact và OS thực thi đúng mọi tình huống.

## 3. Chính sách dữ liệu giữ nguyên

| Nhóm | Kỳ vọng |
|---|---|
| Guest trên máy hiện tại | Giữ sổ qua nâng cấp, restart và lỗi có thể phục hồi. |
| Account A trên máy hiện tại | Giữ owner, sổ và pending trong phiên; không trộn A/B. |
| Đăng nhập đúng UID trên máy mới | Tải phần cloud đã được server xác nhận. |
| Guest/pending chưa sync khi mất hoặc xóa máy cũ | Không cam kết khôi phục sang máy khác. |
| Logout hoặc guest → đăng nhập | Giữ chính sách discard/cleanup đã duyệt; không coi đó là lỗi migration. |
| File encrypted còn nhưng khóa thiếu/sai | Chặn mở, giữ file; không tạo sổ rỗng thay thế. |
| OS tạm chặn khóa/file | Chờ hoặc thử lại; không tự xóa khóa/dữ liệu. |

Không thêm backup thủ công, export/import, paid VIP hoặc thay thuật toán
mã hóa. ENABLE_FINANCIAL_COMMANDS giữ false trong baseline này. Việc bật
command backend, deploy Rules và migration cloud thuộc kế hoạch khác.
Backend mailbox trigger, policy/revision và real emulator tests đã có local.
Node 22.24.0 đã qua local. Không có UAT/staging độc lập; activation vẫn chờ
production rollout/native và migration review được giao riêng;
không dùng storage native acceptance thay thế việc kiểm chứng server authorization.

## 4. D0 — Artifact, ký và thiết bị

| Bản | Mục đích | Giới hạn bằng chứng |
|---|---|---|
| R0: bản ký cũ | Tạo sổ legacy theo đúng schema/adapter của app cũ. | Không tạo dữ liệu theo schema mới rồi giả định app cũ đọc được. |
| R1: release candidate đã ký | Nghiệm thu nâng cấp và hành vi OS, không có test hook hoạt động. | Đây là artifact phải kiểm lại trước phát hành. |
| Q1: QA đã ký, compile release mode | Pause tại checkpoint và dựng lỗi có kiểm soát, giữ logic migration. | Có instrumentation; không phải binary giống hệt R1. |

R0 → R1 phải cập nhật tại chỗ, cùng applicationId/bundle ID và signing
identity tương thích. Không uninstall hoặc clear data để thử “upgrade”.
Nếu dùng identity QA riêng thì cả baseline R0 và Q1 phải cùng QA identity.

Android qua Play phải kiểm chữ ký app thực được Play phân phối: upload key
không tự chứng minh APK sideload có thể nâng cấp bản Play. iOS cần đối chiếu
bundle ID, provisioning và Keychain access group giữa bản cũ/mới.

Ghi metadata tối thiểu: app/SDK SHA, build number, checksum artifact, identity
ký, OS/model, lockfile, build flags liên quan, backend thử và trạng thái hook.
Không ghi private key, token, master key hoặc dump dữ liệu người dùng thật.

Thiết bị đề nghị: một cặp Android và một cặp iPhone để thử chuyển máy; có
Android bộ nhớ thấp, OS mới và OS cũ nhất còn hỗ trợ. Kiểm rules backup
Android 11 trở xuống nếu OS đó còn trong phạm vi hỗ trợ. Simulator/emulator
chỉ bổ sung bằng chứng. Chốt model/OS và kênh cài trước khi chạy D3.

## 5. D0 — Fixture và oracle dữ liệu

Dùng máy/tài khoản thử và dữ liệu tổng hợp; không dùng bản duy nhất của sổ
thật. Guest và account là hai bộ ca riêng. Account A/B có UID thử riêng.

- F-small: đủ bảy box; có category tắt, soft delete, chuyển ví hai vế, cặp
  đầu tư, đối soát/allocation, khoản vay/kỳ trả, owner và sync metadata.
- F-pending: thêm giao dịch chưa sync và pending deletes; chạy offline trước,
  online sau. Ghi rõ phần cloud-confirmed để đối chiếu restore máy mới.
- F-large: 10.000, 50.000 và 100.000 giao dịch tổng hợp có quan hệ hợp lệ.
  Nếu sản phẩm hỗ trợ lớn hơn, mở rộng phạm vi trước khi chốt nghiệm thu.

Tái sử dụng test/hive_encryption_models_test.dart và fixture adapter hiện có.
Harness không tạo tính năng export/backup cho sản phẩm.

Sample để kiểm bằng mắt, VND, không có giao dịch khác:

| Bước | Tiền mặt | Ngân hàng | Tổng |
|---|---:|---:|---:|
| Số dư đầu | 5.000.000 | 10.000.000 | 15.000.000 |
| Thu ngân hàng 2.000.000 | 5.000.000 | 12.000.000 | 17.000.000 |
| Chi tiền mặt 150.000 | 4.850.000 | 12.000.000 | 16.850.000 |
| Chuyển ngân hàng → tiền mặt 500.000 | 5.350.000 | 11.500.000 | 16.850.000 |

Sau migration, số trên giữ nguyên và hai vế chuyển ví vẫn cùng transferId.
Fixture đầu tư/vay/đối soát có expected riêng, không cộng vào sample này.

Oracle đầy đủ so sánh tập ID và toàn bộ trường serialize theo adapter:
currency, owner, sync status, pending queue, liên kết, soft delete, đối soát
và khoản vay. Đếm record hoặc kiểm một tổng số dư chưa đủ.
Sau recovery phải ghi thêm một giao dịch, restart và xác minh giao dịch đó.

## 6. D1 — Checkpoint và cách thử gián đoạn

Current source có observer/checkpoint tại ranh giới I/O và entry point riêng
under tool/storage_qa/. Production không truyền observer. Các điểm dưới đây
là ma trận nghiệm thu cho instrumentation hiện có; chưa phải kết quả kill/reboot.
Giữ thứ tự flush/commit/rename và kiểm guard entry point QA không vào lane phát hành.
Không dùng menu ẩn hoặc credential để bật hook ở R1.

| Điểm | Vị trí |
|---|---|
| C0 | Trước đọc/tạo khóa và trước preparing. |
| C1 | Đang copy một box; replacement chưa flush đủ. |
| C2 | Đã flush/đóng replacement; trước hoặc trong mở lại để verify. |
| C3 | Mọi replacement đã verify, ngay trước committed. |
| C4 | Sau committed, trước rename đầu tiên. |
| C5 | Swap dở; gồm khoảng live → .plain.bak và tmp → live. |
| C6 | Live đã verify, đang dọn backup hoặc trước ghi done. |
| C7 | Sau done, đã có giao dịch mới rồi restart. |

Q1 pause để người dùng dừng tiến trình hoặc reboot thiết bị thật. Bổ sung
fault injection đọc/ghi lỗi bằng Dart, ghi rõ nó là mô phỏng.
Phân biệt force-stop, OS kill có quan sát và reboot; không gộp thành
“power loss đạt”. Không tháo pin/ngắt nguồn cưỡng bức.
Chưa tái lập được một kiểu termination thì ghi NOT RUN.

```mermaid
flowchart TD
    A["Boot: đọc trạng thái migration"] --> B{"Đã committed?"}
    B -- "Chưa" --> C["Bản gốc là nguồn chính"]
    C --> D["Copy mã hóa tạm, flush, đối chiếu"]
    D --> E{"Mọi box đã đúng?"}
    E -- "Không / app bị dừng" --> F["Giữ bản gốc; kiểm lại khi mở app"]
    E -- "Có" --> G["Ghi committed bền vững"]
    B -- "Rồi" --> H["Tiếp tục hoàn tất swap"]
    G --> H
    H --> I["Verify live, dọn backup, ghi done"]
    I --> J["Mở sổ, cho ghi và sync"]
    H -- "Khóa/file chưa truy cập được" --> K["Giữ file, chặn ghi, chờ phục hồi"]
    K --> A
```

Sau commit không quay về backup plaintext để “sửa nhanh”, vì có thể mất
giao dịch mới. Kiểm bằng hành vi rằng sync và đổi owner không ghi vào sổ
trong lúc migration chưa hoàn tất.

## 7. D2 — Đường thử lại và sample UI

Current bootstrap dùng thông báo storage đã dịch và truyền onRetry cho lỗi có thể
thử lại. HiveStorageBootstrap serialize retry; runBootstrap chỉ chạy lại storage
sau khi các nhánh Firebase/DI/localization đã hoàn tất. Không hiển thị raw exception
trên đường lỗi này. Native UI retry/resume vẫn chưa được nghiệm thu.

Tiêu chí đối chiếu implementation hiện có:

1. Phân loại lỗi tại storage boundary: OS tạm chưa cho truy cập, khóa
   thiếu/sai, marker/file không hợp lệ, thiếu dung lượng và I/O khác.
   Dùng mã platform đáng tin cậy; chưa rõ thì không gán nhãn “corrupt”.
2. Dùng lại CcErrorPage với title/message/retryText được dịch; thêm onRetry
   khi có thể phục hồi. Không thêm nút xóa/reset sổ hoặc tự tạo khóa thay
   thế cho kho đã committed.
3. Retry storage tuần tự, không chạy lại toàn bộ Firebase/DI vì có thể đăng ký
   trùng hoặc khởi tạo watcher nhiều lần.
4. Sau mở khóa/giải phóng dung lượng, kiểm lại marker và file trước khi cho
   đọc/ghi/sync. Giữ chính sách owner và cleanup tài khoản.
5. Sửa retry/protection nếu test chứng minh lỗi, rồi kiểm lại bằng R1 mới.

Wording dưới đây là ví dụ của đề xuất gốc; chuỗi thực tế lấy từ i18n hiện có.
Đối chiếu ý nghĩa/hành động và bản dịch khi nghiệm thu:

| Trạng thái | Nội dung | Hành động |
|---|---|---|
| OS tạm chặn | “Chưa thể mở dữ liệu. Hãy mở khóa thiết bị rồi thử lại.” | Thử lại khi truy cập được. |
| Không đủ dung lượng | “Thiết bị không đủ dung lượng để hoàn tất. Dữ liệu hiện có được giữ nguyên.” | Giải phóng dung lượng rồi thử lại. |
| Khóa thiếu hoặc state không hợp lệ | “Chưa thể khôi phục dữ liệu trên thiết bị này.” | Giữ file, hướng dẫn kiểm tra; không reset. |

Các thông báo là tiêu chí UX; code và unit tests không tự chứng minh dữ liệu đã
được bảo toàn trong mọi lỗi OS trên bản ký.
Trên iOS phân biệt trước unlock đầu tiên, file đang mở và file đã đóng:
key có thể khả dụng nhưng file chưa mở lại được. Không mặc định khóa màn
hình phải làm key thất bại. Background chỉ kiểm khi OS thực sự cấp chạy.

## 8. D3 — Ma trận và tiêu chí đạt

| ID | Nhóm | Cách thử | Kết quả bắt buộc |
|---|---|---|---|
| U1 | Upgrade guest | R0 có F-small/F-large, offline; update tại chỗ lên R1. | Đúng đủ bảy box, owner guest, số dư và liên kết. |
| U2 | Upgrade account | R0 có F-pending; update offline rồi online. | Pending/deletes còn trong phiên, chỉ sync đúng UID theo policy. |
| U3 | Sau migration | Ghi mới, restart, mở lại sổ. | Giao dịch mới còn; không dùng lại snapshot cũ. |
| I1 | Trước commit | Q1 tại C0–C3; dừng tiến trình/reboot rồi mở lại. | Bản gốc là nguồn chính; không commit bản copy chưa đủ. |
| I2 | Sau commit | Q1 tại C4–C6; có ca giữa hai rename. | Tiếp tục swap; giữ file và chặn mở nếu trạng thái mơ hồ. |
| I3 | Sau ghi mới | C7 rồi restart nhiều lần. | Không lùi snapshot và không nhân đôi record. |
| B1 | Android backup | Kiểm merged artifact; cloud restore và D2D thật. | Hive, khóa, marker/backup tạm, pending, token/log bị loại đúng phạm vi. |
| B2 | iOS backup | Kiểm file mới/sau migration; restore và chuyển giữa hai iPhone. | Exclusion áp dụng thực; không mang key/sổ device-bound sang máy mới. |
| B3 | Máy mới/UID | Đăng nhập A rồi B bằng tài khoản thử. | Chỉ cloud-confirmed đúng UID; không lẫn sổ/pending của máy cũ. |
| B4 | Thiếu/sai key | Q1 có store committed, dựng lỗi trên dữ liệu thử. | Giữ store, chặn mở; không overwrite key/tạo sổ rỗng. Không thay B1/B2. |
| L1 | Reboot chưa unlock | Quan sát đường OS cho phép chạy/background. | Nếu storage bị chặn thì hoãn an toàn. Không được OS cấp chạy: ghi NOT RUN. |
| L2 | Unlock rồi khóa lại | Tách file đang mở và thao tác cần mở file mới. | Đúng protection thực; không hiểu lỗi tạm là sổ hỏng. |
| L3 | Mở khóa trở lại | Resume hoặc retry theo UI đã duyệt. | Một lần khởi tạo/watch; owner, số dư và queue đúng. |
| S1 | Low storage thật | Máy thử riêng; đo free space; chạy migration/ghi mới. | Giữ bản authoritative, báo đúng lỗi, không giả báo save/sync thành công. |
| S2 | I/O hết chỗ mô phỏng | Q1 dựng write/flush/rename thất bại ở C1/C2/C5. | Không bỏ qua lỗi; phục hồi đúng sau khi điều kiện được sửa. |
| P1 | Sổ lớn | R1 với F-large; đo boot thường và migration riêng. | Đạt ngưỡng duyệt; không treo, ANR hoặc OS termination do workload thử. |

Các ca R1 bắt buộc chạy trên Android và iOS trong phạm vi hỗ trợ.
I1/I2 lặp mỗi checkpoint ít nhất ba lần/nền tảng. Một lần mất/sai dữ liệu
là FAIL; không lấy tỷ lệ trung bình để bỏ qua.
Thiếu điều kiện phải ghi BLOCKED/NOT RUN và lý do, không tự tính PASS.

Không fill dung lượng trên máy cá nhân chứa dữ liệu thật. S1 cần phân biệt
“low storage” với lỗi ENOSPC đã quan sát. Nếu OS tự dọn cache nên chưa phát
sinh lỗi, không dùng S1 để khẳng định ENOSPC đã được xử lý; ghi giới hạn và
dùng S2 bổ sung.

## 9. Hiệu năng — các ngưỡng đề nghị để duyệt

Đo trên R1 không gắn debugger. Tách thời gian tới first frame và tới lúc sổ
sẵn sàng tương tác; splash xuất hiện chưa chứng minh sổ đã đọc được.

- Normal cold start: mục tiêu kiến trúc dưới 2 giây tới first frame.
  Với F-small, đề nghị sổ sẵn sàng trong 2 giây.
- F-large 100.000 giao dịch: đề nghị p95 tới sổ sẵn sàng ≤ 5 giây,
  ít nhất 20 cold start trên thiết bị chậm nhất của ma trận.
- Migration F-large lần đầu: đề nghị ≤ 60 giây, không ANR/mất dữ liệu và
  có trạng thái chờ dễ hiểu khi xử lý lâu.
- Số 5/60 giây là đề xuất mới, chưa phải kết quả đã đo. Nếu baseline không
  đạt, trình kết quả để duyệt tối ưu/ngưỡng; không tự nâng ngưỡng cho test qua.

Ghi RAM đỉnh và dung lượng tạm cần thiết. Kiểm ảnh hưởng của snapshots toàn
bộ record và validate mỗi boot. Không giảm mức so sánh hoặc bỏ bước verify
chỉ để đạt tốc độ trong đợt kiểm thử này.

## 10. Vùng triển khai và kiểm tra hồi quy

| Đợt | Kết quả | Vùng dự kiến |
|---|---|---|
| D0 | Artifact/device checklist; fixture có expected. | Dart fixture/test hiện có; plan này. |
| D1 | Checkpoint/harness riêng; guard loại hook khỏi phát hành. | app_config storage; test/integration_test Dart; bootstrap wiring nếu cần. |
| D2 | Failure classification, retry tuần tự và UI hiện có. | app_config; lib/main.dart chỉ orchestration; message en/vi + PrjLocaleKeys/loader. |
| D3 | Kết quả từng ID và artifact/thiết bị. | Checklist nghiệm thu, không sửa source để hợp thức kết quả. |
| D4 | Fix đã review, regression và R1 cuối được kiểm lại. | Chỉ vùng sở hữu lỗi được chứng minh. |

Chạy package-local analyze/test và root bootstrap/model/DI regression;
generate khi đổi annotation/model. Nếu đổi UI retry, dùng design tokens,
i18n hiện có và reference windows cho overflow/touch/cutout.
Không thêm framework/dependency nếu công cụ hiện có đáp ứng.

Sau thay đổi migration/key/protection, kết quả trên artifact cũ chỉ là
lịch sử. Phải kiểm lại R1 mới ở các ca chịu ảnh hưởng.

## 11. Bằng chứng và điều kiện đóng mục native

Mỗi kết quả ghi: ID ca, R0/R1/Q1, SHA/build/identity ký, thiết bị/OS, fixture,
tác động thực, expected/actual và PASS/FAIL/BLOCKED/NOT RUN.
Không lưu key/token, raw sổ thật hoặc dump secure storage làm bằng chứng.

Theo yêu cầu dọn file kiểm thử trước đó, giữ mã/test Dart và tài liệu plan.
Ảnh/video/trace chỉ tạo khi cần, giữ tạm ngoài repo để review rồi dọn theo
phê duyệt. Không để lại script JS/shell thử một lần hoặc báo cáo log trùng.
Bảng kết quả tổng hợp không nhạy cảm cập nhật vào checklist sau nghiệm thu.

```mermaid
flowchart LR
    A["Test logic local"] --> B["R1 đã ký: upgrade và OS"]
    B --> C["Q1: checkpoint và lỗi mô phỏng"]
    C --> D["Sửa lỗi được chứng minh"]
    D --> E["R1 cuối: kiểm lại"]
    E --> F{"Đủ bằng chứng?"}
    F -- "Chưa" --> G["Giữ mục native mở"]
    F -- "Đủ" --> H["Người dùng duyệt kết quả"]
    H --> I["Xem xét phát hành riêng"]
```

Chỉ đóng mục native khi không mất/sai/trộn dữ liệu, không silent reset,
mọi ca bắt buộc đạt hoặc có ngoại lệ được duyệt rõ, và R1 cuối khớp artifact
xét phát hành. Không đóng toàn bộ OWASP chỉ vì mục này đạt.

## 12. Điểm cần duyệt và điều kiện còn thiếu

- [ ] Duyệt D0–D4 và giới hạn quyền thao tác nêu ở mục 1.
- [ ] Duyệt Q1 release-mode có checkpoint; R1 không có hook hoạt động.
- [ ] Duyệt retry UI chỉ phục hồi an toàn, không xóa/reset dữ liệu.
- [ ] Duyệt dataset 10k/50k/100k và ngưỡng hiệu năng đề nghị.
- [ ] Chốt thiết bị, R0 có signing tương thích và nguồn bản ký R1/Q1 trước D3.

Thông tin thiếu không chặn viết fixture/harness sau duyệt, nhưng chặn
tuyên bố đã test OS: model/OS cụ thể, R0 còn cài được, kênh cài bản ký,
project/tài khoản cloud thử và nơi giữ bằng chứng tạm.

## Tài liệu OS đối chiếu

- [Android Auto Backup](https://developer.android.com/identity/data/autobackup):
  kiểm rules theo OS, cloud backup và D2D riêng.
- [Apple completeUnlessOpen](https://developer.apple.com/documentation/foundation/fileprotectiontype/completeunlessopen):
  mở lại file lúc khóa khác với tiếp tục dùng file đã mở.
- [Apple AfterFirstUnlockThisDeviceOnly](https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlockthisdeviceonly):
  phân biệt trước/sau unlock đầu và khả năng di chuyển key sang máy khác.
