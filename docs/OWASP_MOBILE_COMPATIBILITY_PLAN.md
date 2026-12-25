# OWASP Android/iOS — tương thích và bằng chứng kiểm chứng

## Trạng thái hiện tại — 21/12/2026

**Tái kiểm chứng sau tích hợp tại app `1d840eea`, SDK `0130690f`.** Root analyzer sạch và 163 test trong các nhóm được chọn đều qua. Hai lỗi analyzer cũ đã sửa. Slack đã chuyển sang callable relay trong source; phần mô tả giữ direct reporter ở các checkpoint dưới đây là lịch sử. Command/outbox Firestore vẫn tắt mặc định; checkout thiếu source backend và bộ test Node đã ghi nhận bị xóa, nên chưa tái lập được checkpoint emulator. Bằng chứng mới, đánh giá từng mục và điều kiện còn mở nằm trong [báo cáo verify độc lập](OWASP_INDEPENDENT_VERIFICATION.md).

**Chưa hoàn tất toàn bộ OWASP.** Người dùng đã đồng ý tiếp tục sửa các phát hiện của lần review, với điều kiện giữ luồng đang hoạt động. Phạm vi và ảnh hưởng được ghi trong [bản sửa sau review](OWASP_MOBILE_REMEDIATION.md). Các checkpoint ngày 20/12 bên dưới là lịch sử; bảng hiện tại này được ưu tiên khi trạng thái khác nhau.

| Mục | Kết quả local hiện tại | Điều kiện còn mở |
|---|---|---|
| App Shell | Giữ sửa import của người dùng; bootstrap và environment transport test đều qua; analyzer root sạch. | Chưa xác minh bản ký mới. |
| 2 WebView | LegalDocumentPage có policy riêng: chỉ initial asset và asset được caller duyệt trong cùng root; giữ JavaScript đổi ngôn ngữ, fragment và liên kết Terms → Privacy. Không chạy script ngôn ngữ trên URL ngoài policy. Tổng 7 test policy qua. | Kiểm luồng native Android/iOS, quay lại và nội dung ebook thật. Navigation delegate không kiểm soát mọi subresource của HTML. |
| 5 Backup | Android giữ allowBackup=true nhưng loại root/app_flutter, root/app_webview, files, database và shared preferences bằng cả dataExtractionRules và fullBackupContent. iOS loại Documents, Application Support và Caches; đã sửa URL mutability trong Swift. | XML/source đã kiểm; chưa kiểm merged artifact mới, restore/transfer thật và file protection khi khóa máy. Guest/pending không có phục hồi OS sang máy khác. |
| 6 Hive | Đã triển khai trong app_config và gọi trước khi mở box ở boot. Dùng adapter Hive CE để tạo bản sao tách khỏi box cũ và so sánh đầy đủ dữ liệu đã serialize. Giữ bản gốc đến khi mọi bản thay thế mở được; ghi marker qua file next rồi rename. State lỗi, key thiếu/sai và lỗi verify phải chặn đọc, không tạo fallback plaintext. | Chưa nghiệm thu kill process/power loss thực, thiếu dung lượng thực, OS secure storage và khóa/mở màn hình. Cần đo thời gian boot với sổ lớn; chưa chứng minh mục tiêu dưới 2 giây. |
| 3 Slack | Source hiện dùng callable relaySlack qua callback được inject. SDK direct webhook transport và build inputs đã gỡ. Bộ SDK Slack 22 test, callable adapter 9 test và App Shell relay wiring qua trong lần tái kiểm chứng. | Mobile end-to-end với App Check thật, kiểm artifact mới và thu hồi credential cũ. Checkpoint production trong SLACK_RELAY_MIGRATION.md chưa được kiểm lại live ở lượt này. |
| 7 Firestore | Có candidate Rules phân biệt tài khoản migrated, Dart command/outbox/projection và regression tests qua. ENABLE_FINANCIAL_COMMANDS mặc định false. Checkpoint emulator trước đó là bằng chứng lịch sử. | Source backend functions/index.mjs và bộ test Node hiện thiếu sau cleanup, cần khôi phục hoặc xác định repo sở hữu trước verify/deploy. Còn product flows, migration và staging trước activation. |
| 1, 4, 8a–c | Guard và các sửa nguồn trước đó được giữ. Lần review đã chạy 4 Dio và 25 Slack test qua. | Artifact TLS/permission/signing, CI clean checkout Linux/macOS và các luồng native vẫn cần bằng chứng. |

**Bằng chứng migration.** Toàn bộ 20 test app_config qua (gồm 14 ca migration/recovery). Hai fixture ở App Shell đi qua đủ bảy box thật cho guest và account: application, wallet, category, transaction, budget, reconciliation, loan. So sánh đầy đủ bytes serialize theo adapter; kiểm owner, pending deletes, metadata sync, số dư, soft delete, cặp đầu tư, allocation đối soát, installment và giao dịch phát sinh sau chuyển đổi/restart. Các ca recovery dựng lại trạng thái trước commit và swap dở; chúng không thay cho kill process thực trên thiết bị.

**Kiểm chứng cuối.** Toàn bộ 41 test App Shell qua, bao gồm fixture migration và theme storage theo boot mã hóa; 20 app_config, 23 sync client, 10 ca financial failure/batch/account settings/wallet và 7 policy WebView qua. Analyzer root, app_config và cc_micro_features sạch. Test Assistant trong App Shell vẫn in cảnh báo thiếu key localization trong harness; assertion đều qua. Lần chạy thiết bị sau review phát hiện BridgePackageModule cũ thiếu AccountCleanupProvider dù implementation đã có annotation. Đã generate lại bridge trước App Shell; thêm test resolve provider và RoutingStrategy qua graph generated. Sau sửa, toàn bộ 42 test App Shell và 9 bridge qua. Không đổi bố cục, typography hoặc chuỗi giao diện.

**Giới hạn tái sử dụng.** Hive CE chưa có API public để serialize record độc lập. HiveRecordCodec cô lập hai import implementation binary của phiên bản được pin; chỉ dùng adapter đã đăng ký, không tự viết thuật toán mã hóa. Hai ignore implementation_imports có lý do tại chỗ; không tắt lint toàn package. Khi nâng Hive CE phải chạy lại toàn bộ fixture/migration tests. Không thay hợp đồng hoặc định dạng model tài chính; follow-up startup đã đồng bộ lại registration DI generated theo annotation hiện hữu.

```mermaid
sequenceDiagram
    participant Boot
    participant Migration
    participant Legacy as Original boxes
    participant Temp as Encrypted replacements
    Boot->>Migration: After adapters, before normal box opens or sync
    Migration->>Legacy: Read complete adapter snapshots
    Migration->>Temp: Write detached records, flush, reopen, compare
    alt Every record verified
        Migration->>Migration: Atomically install committed marker
        Migration->>Temp: Finish all swaps and validate replacements
        Migration->>Legacy: Remove original backup files
        Migration-->>Boot: Configure shared opener and continue
    else Any failure
        Migration-->>Boot: Recovery error; retain authoritative files
    end
```

## Quyết định và tiêu chí mục 5 và 6

**Trạng thái cập nhật theo quyết định người dùng.** Đã duyệt tải lại dữ liệu cloud theo đúng UID và loại secret, token, khóa thiết bị, log, cache khỏi backup OS. Guest dùng dữ liệu local và được khuyến nghị đăng nhập để sử dụng cloud. Pending chờ kết nối internet để đồng bộ, đối chiếu bản cũ/bản mới theo datetime hiện có. Sao lưu/khôi phục thủ công và export/import dữ liệu nằm ngoài phạm vi. Mục 6 đã có triển khai local sau khi người dùng đồng ý sửa; các điều kiện nghiệm thu native còn mở như bảng trạng thái hiện tại. Quyết định này thay các đề xuất phục hồi guest/pending và file xuất trong các bảng đánh giá cũ bên dưới.

### 5 — Khôi phục sổ và phạm vi bảo vệ file

| Nhóm dữ liệu | Phương án |
|---|---|
| Sổ của tài khoản đã sync | Đã duyệt. Đăng nhập đúng UID để tải lại phần máy chủ đã xác nhận. |
| Sổ guest | Lưu local theo luồng hiện hữu. Khuyến nghị đăng nhập để sử dụng cloud data. Sao lưu guest nằm ngoài phạm vi. |
| Phần pending | Giữ dữ liệu và hàng đợi local trong vòng đời phiên hiện hữu, chờ internet để đồng bộ. Giữ logic so sánh bản cũ/bản mới theo datetime, cùng quy tắc xung đột, đối soát và logout đã thống nhất. |
| Secret, token, khóa thiết bị, log và cache tải lại được | Đã duyệt loại khỏi backup OS. Áp quy tắc theo thư mục dữ liệu nội bộ đã phân loại. |
| Export/import dữ liệu | Theo xác nhận người dùng, sản phẩm hiện chưa sử dụng tính năng này. Ngoài phạm vi triển khai. |

Tải lại dữ liệu cloud sau khi xác minh đúng UID, giữ cô lập A/B. Kiểm thử pending khi offline rồi online với local mới hơn cloud, cloud mới hơn local và timestamp bằng nhau theo chính sách hiện hữu. Giữ cả hàng đợi xóa và bảo vệ kỳ đối soát. Việc duyệt mục này chỉ chốt chính sách dữ liệu, không xác nhận các ca kiểm thử đã đạt.

iOS áp lớp bảo vệ file sau khi rà đúng đường dẫn nội bộ. Khi khóa màn hình hoặc trước lần mở khóa đầu tiên, nếu OS chưa cho đọc file thì hoãn tác vụ và thử lại lúc có quyền đọc. Nghiệm thu tải cloud đúng UID trên máy mới, pending đồng bộ sau khi có mạng trên máy hiện hữu, sync tiếp tục sau mở khóa và các đường dẫn bị loại khỏi backup đúng phạm vi. Phục hồi guest/pending trên máy khác và file export/import được bỏ khỏi điều kiện phát hành.

### 6 — Mã hóa sổ trên thiết bị và migration

Phạm vi gồm sáu box wallet, category, transaction, budget, reconciliation, loan cùng dữ liệu tài khoản nhạy cảm trong application (owner, profile, hàng đợi xóa). Inventory các file liên quan và phân biệt dữ liệu tài chính với cache tỷ giá trước khi chốt danh sách. Dùng lớp mở box dùng chung cho mọi reader/writer và migration. Tạo khóa ngẫu nhiên riêng từng bản cài, lưu qua Keychain/Android Keystore hoặc lớp secure storage có bảo vệ tương ứng. Không buộc đăng nhập mạng hay xác thực sinh trắc học cho mỗi lần mở sổ. Chọn thư viện có mã hóa và kiểm tra toàn vẹn phù hợp sau thử tương thích với adapter/version đang dùng.

1. Cài mới tạo kho mã hóa ngay. Khi nâng cấp, giữ khóa ghi độc quyền trên cả sổ, tạm dừng sync và chặn đổi chủ sở hữu trong lúc chuyển. Kiểm tra key, dung lượng và đường phục hồi trước khi ghi. Khóa/owner thiếu hay sai phải trả lỗi phục hồi, không khởi tạo sổ trống thay sổ cũ.
2. Sao chép dữ liệu sang vùng tạm, giữ nguyên ID, số tiền, currency, kỳ khóa, hai vế đầu tư/chuyển ví và pending deletes. Flush, đóng, mở lại và so sánh toàn bộ giá trị nghiệp vụ. Không đánh dấu hoàn tất theo số bản ghi đơn thuần.
3. Chuyển toàn bộ sổ bằng một mốc commit bền vững. Trước commit, sổ cũ là nguồn chính. Sau commit, sổ mới là nguồn chính, kể cả nếu app bị kill trước khi dọn file cũ. Lúc khởi động, đọc mốc để phục hồi đúng phía rồi mới cho ghi/sync.
4. Sau xác minh, dọn bản plaintext cũ và file tạm theo cách OS hỗ trợ. Sau khi đã có giao dịch mới, rollback ứng dụng phải dùng bản còn đọc được định dạng mới; phục hồi từ bản cũ có thể làm mất giao dịch mới. Logout phải tuân theo chính sách xóa dữ liệu của phiên, kể cả file tạm thuộc A.

Nghiệm thu trên bản nâng cấp có dữ liệu thật dạng fixture: kill trước/sau commit, thiếu dung lượng, khóa không truy cập được, owner sai UID, guest offline, pending khi mất mạng rồi online, mở lại sau khóa màn hình và logout A/login B. Đối chiếu số dư, bản ghi đối soát, các cặp đầu tư và queue trước/sau. Chỉ phát hành migration sau khi được duyệt và các ca này đạt. Migration bảo toàn sổ local trên máy hiện hữu; triển khai mục 6 độc lập với tính năng backup thủ công.

**Giới hạn theo chính sách đã chốt.** Guest và pending còn phụ thuộc vào dữ liệu local. Khi mất máy hoặc xóa dữ liệu app trước lúc sync thành công, cloud chỉ phục hồi được phần đã được máy chủ xác nhận. Khuyến nghị đăng nhập để dùng cloud vẫn cần đi cùng việc chờ đồng bộ hoàn tất.

## Kết quả sau duyệt A–D (working tree, 20/12/2026)

**Kiểm chứng sau sửa.** Analyzer tại root đã sạch. Test đã qua gồm 39 App Shell, 8 bridge, 23 đồng bộ Firestore, 10 localization, 24 SDK Slack, 4 Dio, 3 WebView và 3 ca authorization trên Firestore emulator. Các ca emulator bao gồm từ chối list/read/write/delete chéo UID và bảo vệ trường paid VIP trên profile cũ.

**A.** Đã generate lại DI của App Shell cho AccountCleanupProvider, bổ sung tám thông báo dọn tài khoản trong năm locale và đồng bộ codegen. Đã stage lockfile và cấu hình Dependabot để review cùng CI. Hai đường gửi lỗi Slack dùng chung ID băm từ headline, chuyển key cũ sang ID khi nạp state, giữ quota và khả năng nhận diện lỗi lặp sau restart. ID ổn định phục vụ dedup, không dùng làm credential. Test có file trạng thái cũ với email và token giả, kiểm tra file sau migration rồi mở lại.

**B.** Test guard transport và policy WebView đạt. GET bốn trang trên host app-qltc.vercel.app (login, terms-of-service, privacy-policy, delete-account) trả HTTP 200. Ebook hiện trỏ tới terms-of-service. Trang pháp lý local dùng JS để đổi ngôn ngữ; terms chứa liên kết tương đối tới privacy_policy.html. HTTP 200 chưa xác nhận nội dung ebook, JS hay thao tác quay lại trên thiết bị. Đã chạy lại :app:processProdReleaseMainManifest thành công. Manifest mới không còn bốn quyền storage rộng, có allowBackup=false, dataExtractionRules và networkSecurityConfig. Manifest cũ trên máy trước đó còn ba quyền storage. Fingerprint SHA-256 của certificate trong AAB local cũ khớp certificate upload key đang cấu hình trên máy. Prod env local dùng mặc định HTTPS:443; hai mục Slack có giá trị trong file local, còn workflow CI loại chúng. Không ghi giá trị credential vào báo cáo. Điều kiện release: kiểm manifest merge mới từ chính revision sẽ ship, certificate/entitlements và thực hiện trên Android/iOS luồng login, tỷ giá, mở tài liệu, chọn ảnh, xuất file, từ chối quyền. Chưa có kết quả từ staging/bản ký mới.

**C1. Phương án Slack release.** Giữ CcFeedbackReporter/CcCrashReporter ở composition root. Endpoint feedback kiểm Firebase ID token phía server, endpoint crash cho guest và user kiểm App Check phía server. Mỗi endpoint chỉ chấp nhận schema riêng, giới hạn kích thước, redaction, quota và định tuyến cố định tới webhook server tương ứng. Server lưu credential trong secret store. App chỉ báo thành công khi relay đã nhận bền vững, dùng event ID để retry không nhân đôi. Giữ Crashlytics làm đường crash hiện hữu. Chạy thử staging với user, guest, mất mạng, Slack 429/5xx. Chỉ chuyển cấu hình sau khi hai luồng đạt; xoay webhook cũ theo kế hoạch chuyển đổi. Chưa có endpoint staging đã xác định để thử gửi.

**C2. Phương án Hive cập nhật theo quyết định người dùng.** Secret và cache được loại khỏi backup OS. Guest dùng local, khuyến nghị đăng nhập để dùng cloud. Pending chờ mạng và đồng bộ theo datetime hiện hữu. Export/import và backup thủ công ngoài phạm vi. Migration chạy độc quyền trước khi mở box cho ghi, sao chép sổ cũ sang sổ mã hóa, flush, mở lại và đối chiếu đủ ID, kiểu, giá trị, quan hệ hai vế cùng queue. Ghi mốc chuyển đổi bền vững trước khi cho phép ghi vào bản mới. Trước mốc giữ sổ cũ; sau mốc dùng sổ mới có cả giao dịch phát sinh sau chuyển đổi. Kiểm kill từng bước, lỗi khóa, thiếu dung lượng, guest offline, pending rồi online và logout A/login B. Thiết kế migration vẫn chờ duyệt.

**D. Diff authorization.** Đọc release rules mặc định của project Firebase sosachxin bằng API chỉ đọc. Release báo updateTime 2026-12-09T23:08:41.464508Z. Production yêu cầu UID khớp cho document người dùng, deletions và cả bảy collection. Bản candidate tại security/firebase/firestore.rules giữ các quyền chủ sở hữu này và giới hạn create/update trong profile ở document settings. Khi tạo settings, client không được đính kèm hasPaidVip. Khi cập nhật, chỉ từ chối thay đổi trường này để app cũ vẫn có thể cập nhật currency trên document đã chứa trường lịch sử. Khi xóa tài khoản, chủ sở hữu vẫn xóa được document. Không dùng giá trị cũ trong profile làm nguồn xác minh quyền trả phí. Test emulator gồm owner, UID khác, guest, các path cũ, field lịch sử, ghi cấu hình và xóa. Bản candidate chưa triển khai. Trước deploy cần đối chiếu client nào còn ghi profile document khác settings và chạy staging với phiên bản app cũ. Rules kiểm ownership không khóa các giao dịch đã đối soát: để enforce nghiệp vụ phía server cần quyết định riêng về nguồn kỳ đóng đáng tin cậy, phân quyền thay đổi kỳ và cách xử lý xóa toàn bộ tài khoản.

## Kết quả xác minh lại ngày 20/12/2026 — các mục cần phê duyệt

Đối chiếu working tree app tại HEAD `80abc9bd` và SDK tại `1d4ae999` với [checklist tích hợp SDK](../shared/cc_core_sdk/integrate_OWASP.md). Các bảng đánh giá bên dưới phần này ghi lại phương án ban đầu. Trạng thái hiện tại và phạm vi xin duyệt nằm ở bảng sau.

| Mục | Bằng chứng hiện tại | Phần còn thiếu và điều kiện nghiệm thu |
|---|---|---|
| 1 TLS | Runner từ chối disableSsl. Dio có guard HTTPS:443 mặc định ở profile/release, 4 test policy qua. Android có cấu hình debug tách riêng. | Cờ ENFORCE_HTTPS_443=false bỏ cả kiểm scheme trong interceptor. Kiểm giá trị CI và hợp đồng endpoint trước khi đổi ý nghĩa cờ. Kiểm login và FX trên bản ký. |
| 2 WebView | WebCubit giới hạn origin, port và hỗ trợ allowlist. 3 test qua. Caller ebook có allowlist nhưng URL hiện trỏ tới trang điều khoản. LegalDocumentPage tải asset và dùng JS để chọn ngôn ngữ, chưa giới hạn navigation tại delegate. | Xác nhận nội dung ebook và kiểm link ra ngoài của tài liệu local. Giữ JS đổi ngôn ngữ trên tài liệu gốc. Test cả hai luồng và chỉ đánh dấu đã xem theo hành vi sản phẩm được duyệt. |
| 3 Slack | SDK có quota, backoff, lọc thông tin trong payload và kiểm trạng thái attestation cục bộ. App vẫn tạo reporter trực tiếp từ dart-define. CI bỏ cả hai webhook khi tạo prod.json. | Bản CI thiếu đường gửi Slack nếu không có cấu hình khác; bản tự build có thể đóng gói secret nếu được truyền giá trị. Duyệt relay phía server nếu cần giữ Slack release. Giữ chính sách feedback dành cho người đăng nhập hiện tại và crash cho guest. Test end-to-end bằng môi trường staging. |
| 4 Quyền | Đã gỡ quyền lưu trữ rộng khỏi flavor prod, bỏ purpose strings cho Documents/photo-library write không có runtime flow, và giữ lazy request/fallback cho camera, microphone, location và notification. | Xác nhận manifest merge, chọn ảnh, lưu/xuất file và trạng thái quyền bị từ chối trên thiết bị. |
| 5 Backup | Android đã tắt backup và loại device transfer. iOS loại cả Documents và áp lớp bảo vệ file. | Phạm vi rộng có thể chặn phục hồi bản duy nhất của guest. Duyệt danh sách đường dẫn, luồng đổi máy và cách phục hồi dữ liệu pending trước phát hành. |
| 6 Hive | TransactionLocalDataSource vẫn mở box không truyền cipher. | Duyệt thiết kế và kiểm phục hồi cùng mục 5 trước khi migration. Cần chứng minh sổ cũ còn đọc được sau gián đoạn hoặc thiếu key. |
| 7 Firestore | Test emulator chạy lại qua với owner, guest, tài khoản khác và 7 collection. Rules giới hạn trường paid VIP trong profile/settings. | Đối chiếu rules production với bản cục bộ. Chạy staging với app cũ và nghiệp vụ đối soát trước khi duyệt deploy. |
| 8a CI | Actions đã ghim SHA, CI enforce lockfile. pubspec.lock và .github/dependabot.yml vẫn untracked. | Đưa file vào cùng thay đổi review được, chạy từ clean checkout trên các runner mục tiêu. |
| 8b Signing | Gradle dùng release key khi có cấu hình, còn thiếu thì để unsigned. | Kiểm chứng certificate của artifact CI và bước phân phối khi thiếu key. |
| 8c Logging | SDK chặn .Log ngoài debug; Smart Entry đã giảm log nội dung. CcSlackCrashReporter vẫn tạo throttle key từ headline gốc, CcSlackAlertSupport ghi key đó ra file JSON sau lần gửi thành công. | Duyệt thay key bằng định danh lỗi không chứa nội dung người dùng. Test với dữ liệu giả cho cả file trạng thái, log debug và payload; giữ dedup/quota qua lần mở app sau. |

**Test chạy lại.** 4 test Dio, 3 test WebView, 23 test cc_sdk_slack và bộ ownership Firestore trên emulator đều qua. Bộ Slack dùng môi trường test, chưa xác minh webhook trong artifact phân phối.

**Chặn xác minh App Shell.** Test environment_transport_test chưa chạy tới assertion vì DI generated gọi AutoRouteStrategy với 3 đối số, constructor hiện cần 4 (thêm AccountCleanupProvider). Đề nghị chạy generator theo repo, kiểm registration rồi chạy lại test root. Lỗi compile này độc lập với kết quả bốn test Dio.

**Analyzer hiện tại.** flutter analyze --no-pub tại root kết thúc với 18 issues, gồm getter dịch account_cleanup_retry/account_cleanup_failed chưa được định nghĩa và lỗi thứ tự import. Bổ sung vào nhóm A việc đồng bộ locale keys với JSON và sửa import trước khi chạy lại analyzer.

**Thứ tự xin duyệt.** A — đồng bộ DI, chốt lockfile và sửa throttle key kèm regression test. B — xác minh cấu hình TLS, WebView, quyền và signing trên staging/thiết bị. C — chọn phương án Slack release và thiết kế phục hồi backup/Hive trước thay đổi dữ liệu. D — đối chiếu Firestore rules production ở chế độ chỉ đọc trước khi đề xuất diff triển khai.


**Trạng thái: chờ duyệt các thay đổi hành vi.** Các mục ghi “bản nháp” đã có diff trong working tree, chưa phát hành. Có thể duyệt từng mục. Mục 6 mới là thiết kế. Các sửa lỗi tài khoản, giao dịch và tỷ giá từ checkpoint trước đó là phạm vi đã duyệt riêng. Flutter Web thuộc đợt sau. Chính sách cache SDK Firestore theo tài liệu accounts-privacy.md và được xử lý trong luồng riêng.

| # | Luồng hiện tại và bản nháp | Ảnh hưởng cần quyết định | Hướng đề nghị và điều kiện nghiệm thu |
|---|---|---|---|
| 1 | Bản prod mặc định xác thực chứng chỉ. Runner có tùy chọn bỏ kiểm tra. Bản nháp từ chối tùy chọn này; Dio yêu cầu HTTPS, Android chặn cleartext, iOS bỏ ngoại lệ forward secrecy cho hai nhóm tên miền. | Endpoint HTTP nội bộ, proxy debug, endpoint TLS cũ có thể ngừng kết nối. Dio cũng thôi retry HTTP 403; nếu API nào đang dùng 403 cho lỗi tạm thời, hành vi retry sẽ đổi. | Giữ xác thực TLS cho prod. Xác minh đăng nhập, đồng bộ, tỷ giá, Remote Config trên Android/iOS, cả đổi mạng và mạng yếu. Kiểm riêng retry lỗi mạng và quyền bị từ chối. |
| 2 | WebView mobile trước đây bật JavaScript và cho chuyển sang gần như mọi domain. Bản nháp tắt JavaScript, chỉ cho điều hướng HTTPS cùng origin. | Ebook hoặc điều khoản dùng JavaScript, redirect sang CDN/domain khác hoặc mở liên kết ngoài có thể không dùng được. URL ebook thật còn thiếu. | Giữ luồng hiện tại đến khi có URL và kiểm tra được nội dung, redirect, liên kết ngoài, thao tác quay lại và thông báo lỗi. Chọn chính sách theo loại tài liệu trước khi bật giới hạn. |
| 3 | Pipeline có thể đóng gói Slack webhook cho crash report và phản hồi. Bản nháp bỏ webhook khỏi phân phối, chỉ cho dùng trực tiếp trong debug. Crashlytics vẫn được đăng ký. | Bản nháp ngắt gửi phản hồi Slack và cảnh báo crash Slack trên release. Người dùng có thể thấy thao tác gửi phản hồi thất bại. | Giữ chức năng bằng cách chuẩn bị dịch vụ chuyển tiếp phía server, có xác thực phù hợp với cả luồng guest hiện có, giới hạn tần suất và kiểm soát dữ liệu. Kiểm tra gửi thành công và lỗi mạng trên cả hai nền tảng trước khi chuyển app sang dịch vụ mới. Phối hợp xoay webhook cũ lúc chuyển đổi. |
| 4 | Manifest prod còn xin quyền bộ nhớ rộng dù tài liệu nói đã gỡ. Bản nháp gỡ bốn quyền; iOS bỏ mô tả vị trí luôn luôn, giữ quyền khi sử dụng. | Chọn ảnh, chụp hóa đơn, lưu/xuất file, mở tài liệu phải tiếp tục hoạt động ở phiên bản OS thấp nhất. | Kiểm trên máy thật với quyền cho phép, từ chối và bị thu hồi; kiểm manifest đã merge và purpose strings của bản phân phối. |
| 5 | Bản nháp Android tắt backup và loại dữ liệu khỏi chuyển máy. iOS loại thư mục Documents khỏi backup, đổi lớp bảo vệ file Hive; khi máy khóa, việc mở lại file có thể thất bại. | Guest và tài khoản còn giao dịch chưa sync có thể mất đường phục hồi khi đổi máy. Documents có thể chứa cả file người dùng đã xuất. iOS sync nền cần kiểm lúc khóa màn hình. | Trước tiên phân loại file tạm, ledger, file xuất và dữ liệu có thể tải lại. Chỉ loại các đường dẫn đã duyệt. Nghiệm thu đổi máy cả guest và tài khoản, pending writes, xuất file và background sync. |
| 6 | Hive hiện mở các box tài chính không truyền cipher. Chưa thay định dạng hay chuyển đổi dữ liệu. | Migration lỗi, thiếu khóa, app bị kill hoặc thiếu dung lượng có thể làm mất khả năng mở sổ cũ. Downgrade app sau khi chuyển đổi cũng cần chính sách rõ. | Dùng thư viện được hỗ trợ và khóa riêng trên thiết bị. Sao chép sang box mới, mở lại và đối chiếu kiểu, khóa, số bản ghi và giá trị trước khi chuyển. Test cài mới offline, nâng cấp sổ cũ, kill/retry từng bước, lỗi ổ đĩa, khóa không truy cập được, logout trong lúc sync và đăng nhập B. Khi lỗi, giữ nguyên bản gốc và báo lỗi phục hồi; không tự tạo sổ rỗng thay thế. |
| 7 | Thêm bộ Firestore rules cục bộ cho bảy collection của app, kiểm UID phía server. Dữ liệu profile ghi vào settings; từ chối trường hasPaidVip do client gửi. | Triển khai bộ rules này thay rules production có thể chặn app cũ, dịch vụ khác hoặc tài liệu lịch sử có trường thừa. Một số lọc nghiệp vụ như kỳ đối soát mới được kiểm ở app. | So sánh với rules production và inventory mọi client trước khi hợp nhất. Emulator đã kiểm owner, guest, tài khoản khác, collection ngoài danh sách. Cần kiểm bản cũ, xóa tài khoản và tài liệu lịch sử trên staging trước khi deploy. |
| 8 | Bản nháp bỏ ký release bằng debug key khi thiếu upload key, ghim revision GitHub Actions, khóa phụ thuộc Dart, bật đề xuất cập nhật và bỏ một số log chứa prompt/số tiền/URL request. | Build local thiếu khóa chỉ tạo artifact unsigned. CI đa nền tảng cần resolve được lockfile. Đội vận hành sẽ nhận ít nội dung chẩn đoán hơn. | Giữ log loại sự kiện và mã lỗi. Xác minh build kiểm tra không có khóa, ký đúng khi có khóa, chất lượng crash report và lockfile trên Linux/macOS. Kiểm trong luồng không phát hành trước. |

## Nguồn cần đối chiếu khi review

- TLS và retry: `lib/core/runner/environment_runner.dart`, `modules/data_config/lib/core/config/retrofit/interceptors/request_interceptor.dart`, `modules/data_config/lib/core/di/module/data_module.dart`, `modules/app_config/lib/core/config/http/env/http_prod.dart`.
- Android và iOS: `android/app/src/{main,prod}/AndroidManifest.xml`, `android/app/src/main/res/xml/`, `android/app/build.gradle.kts`, `ios/Runner/Info.plist`, `ios/Runner/AppDelegate.swift`.
- Tài liệu và phản hồi: `shared/cc_micro_features/lib/features/web/presentation/cubit/web_cubit.dart`, `lib/core/di/module/dependencies.dart`, `modules/app_config/lib/core/config/app/prj_env.dart`.
- Phân phối và rules: `.github/actions/flutter-setup/action.yml`, `.github/workflows/firebase-app-distribution.yml`, `security/firebase/firestore.rules`. Backend emulator scripts from the earlier verification checkpoint were removed during cleanup; see `docs/FIRESTORE_BUSINESS_AUTHORIZATION_VERIFICATION.md` for retained evidence and the current limitation.

Sau duyệt, thực hiện từng nhóm độc lập để có thể hoàn tác riêng. Với thay đổi định dạng dữ liệu, hoàn tác phải có đường đọc dữ liệu đã chuyển và dữ liệu tạo mới. Báo cáo kết quả test/analyze, kiểm chứng native và điều kiện còn mở theo từng nhóm trước khi phát hành.

## Kết quả kiểm tra trên working tree

- `melos run test` đã qua ở 16 package có test. Domain có 879 test qua, một test screenshot được cấu hình bỏ qua.
- App Shell có 39 test qua khi chạy riêng bằng `flutter test --no-pub`.
- `melos run analyze` qua ở 17 package. `flutter analyze --no-pub` tại root báo “No issues found”.
- Bộ kiểm thử quyền Firestore qua trên emulator với project demo. Rules production chưa được kiểm tra hoặc triển khai.
- Chưa kiểm chứng trên thiết bị Android/iOS, bản ký phát hành, khôi phục backup hoặc dịch vụ Slack thật. Các kết quả trên không thay thế kiểm tra tương thích trong bảng.

The Firestore SDK cache policy was separately approved after this plan. See accounts-privacy.md. The approval covers clearing local SDK persistence before the next login, including failure recovery and login gating.

## Đánh giá chi tiết để duyệt phạm vi

Bảng cũ gộp nhiều thay đổi có độ rủi ro khác nhau. Chỉ mục 6 cần migration dữ liệu. Chỉ mục 3 cần thêm dịch vụ server nếu tiếp tục gửi Slack mà giữ credential ở server. Các mục còn lại có thể thực hiện thành bản sửa nhỏ. Trong mỗi mục, chính sách bảo mật và cách triển khai bản nháp được đánh giá riêng.

### Thang điểm và mức chắc chắn

Hai thang điểm dưới đây là đánh giá kỹ thuật phục vụ quyết định dự án, không phải CVSS hay điểm do OWASP cấp. Điểm bảo mật xét khả năng tiếp cận, điều kiện xảy ra và thiệt hại tới dữ liệu/chức năng. Điểm ảnh hưởng xét nguy cơ hồi quy nếu áp dụng nguyên bản nháp, phạm vi người dùng và khả năng phục hồi. Mức 1–2 thấp, 3–4 vừa, 5–6 đáng kể, 7–8 cao, 9–10 rất cao. Điểm cao cần ưu tiên kiểm chứng, không đồng nghĩa bắt buộc triển khai bản nháp ngay.

“Xác nhận source” nghĩa là đã thấy cơ chế hoặc cấu hình trong source/diff. “Có điều kiện” nghĩa là cần thêm cấu hình triển khai, nội dung thực hoặc quyền truy cập mới gây hậu quả. “Chưa xác minh production” nghĩa là chưa thể kết luận hệ thống đang triển khai mắc lỗi đó. Điểm có điều kiện mô tả kịch bản nêu tại mục, không đại diện cho sự cố đã xảy ra.

| Mục | Vấn đề tương ứng | Mobile Top 10 2024 | Rủi ro bảo mật /10 | Ảnh hưởng bản nháp /10 | Kết luận phạm vi |
|---|---|---|---:|---:|---|
| 1 | Tùy chọn bỏ xác thực TLS, chính sách transport | M5, M8 | 6 có điều kiện | 5 | Bản sửa cục bộ, tách retry 403 |
| 2 | Biên tin cậy khi mở URL trong WebView | M4, M8 | 4 có điều kiện | 6 | Bản sửa cục bộ sau inventory URL |
| 3 | Credential Slack có thể được đóng gói trong app | M1 | 8 nếu đã phân phối webhook thật | 8 | Thay kiến trúc tích hợp, cần chuyển tiếp server |
| 4 | Quyền truy cập vượt nhu cầu | M6, M8 | 4 có điều kiện | 4 | Bản sửa cấu hình, kiểm plugin và OS |
| 5 | Chính sách backup và bảo vệ file chưa được phân loại | M9, M6 | 5 có điều kiện | 9 | Quyết định phục hồi dữ liệu trước khi đổi |
| 6 | Ledger Hive thiếu lớp mã hóa cấp ứng dụng | M9 | 6 khi file bị truy cập trái phép | 9 | Migration có rủi ro dữ liệu, duyệt riêng |
| 7 | Cần chứng minh authorization phía server | M3 | Chưa chấm thực tế; 9 nếu rules cho truy cập chéo UID | 8 | Kiểm rules đang deploy trước khi hợp nhất |
| 8a | Dependency và GitHub Actions chưa cố định đầy đủ | M2 | 5 tiềm tàng | 3 | Bản sửa CI, không cần đổi domain logic |
| 8b | Release có fallback debug signing | M8 | 4 có điều kiện | 5 | Đổi quy trình tạo artifact khi thiếu key |
| 8c | Log prompt, phản hồi AI, số tiền | M6, M9 | 6 khi log thu thập nội dung thật | 2 | Redaction cục bộ, giữ event và mã lỗi |

### 1. TLS và retry

**Đối chiếu** M5 Insecure Communication, M8 Security Misconfiguration, MASVS-NETWORK-1. API truyền dữ liệu cần xác thực endpoint và bảo vệ transport. [MASVS-NETWORK-1](https://mas.owasp.org/MASVS/controls/MASVS-NETWORK-1/)

**Bằng chứng và nguyên nhân.** Source trước bản nháp có callback luôn trả true trong `EnvironmentRunner` khi `disableSsl=true`. Khi tùy chọn được bật, client mất khả năng từ chối chứng chỉ không hợp lệ. `lib/main_prod.dart` hiện gọi runner với mặc định false. Chưa có bằng chứng production đang bỏ xác thực. Android target hiện đại đã có mặc định hạn chế cleartext, nên thiếu XML cấu hình riêng tự nó chưa chứng minh HTTP đang được cho phép. Ngoại lệ ATS cũ chỉ nới yêu cầu forward secrecy cho các domain được liệt kê, không tương đương chấp nhận mọi chứng chỉ.

```mermaid
flowchart LR
    A[App gọi HTTPS] --> B{Kiểm chứng chỉ}
    B -->|Hợp lệ| C[API nhận request]
    B -->|Không hợp lệ| D[Từ chối kết nối]
    E[Tùy chọn cũ disableSsl] -.-> F[Bỏ qua bước kiểm tra]
    F -.-> C
```

**Điểm 6/10 bảo mật, 5/10 ảnh hưởng.** Thiệt hại có thể liên quan dữ liệu tài chính hoặc credential trên request bị ảnh hưởng, nhưng cần tùy chọn không an toàn được bật và có đường mạng phù hợp. Áp HTTPS trên mọi endpoint có thể chặn debug hoặc môi trường nội bộ.

**Phạm vi duyệt.** 1a chặn bypass trên bản phân phối. 1b kiểm endpoint rồi áp HTTPS cho các client thực sự dùng. 1c xem lại ngoại lệ ATS theo endpoint. 1d quyết định retry 403 độc lập. Bỏ retry 403 không trực tiếp khắc phục lỗi xác thực TLS và không làm tăng quyền của request. Giữ retry theo hợp đồng API hiện tại đến khi kiểm chứng được semantics của mã lỗi.

**Điều kiện qua.** Provider login, Firestore, tỷ giá và Remote Config chạy được trên OS hỗ trợ. Endpoint sai chứng chỉ bị từ chối. Lỗi mạng vẫn retry đúng và thao tác ghi không tạo bản ghi trùng.

### 2. WebView tài liệu

**Đối chiếu** M4 Insufficient Input/Output Validation, M8 Security Misconfiguration, MASVS-PLATFORM-2. Cần kiểm soát nội dung và chức năng WebView được phép sử dụng. [MASVS-PLATFORM-2](https://mas.owasp.org/MASVS/controls/MASVS-PLATFORM-2/)

**Bằng chứng và nguyên nhân.** `WebCubit` trước bản nháp bật JavaScript, nhận URL từ caller và cho điều hướng rộng, chỉ chặn một URL prefix YouTube. Điều này mở rộng nội dung được tải ngoài tài liệu ban đầu. Chưa thấy bằng chứng trong đoạn source đã xem về JavaScript bridge lộ chức năng native, XSS cụ thể hoặc dữ liệu nhạy cảm đang gửi sang trang ngoài. Bật JavaScript tự nó không đủ kết luận có lỗ hổng đã khai thác được.

```mermaid
flowchart LR
    A[URL từ caller] --> B[Kiểm URL ban đầu]
    B --> C[Tài liệu trong WebView]
    C --> D{Redirect hoặc bấm link}
    D -->|Được duyệt| E[Mở nội dung hợp lệ]
    D -->|Ngoài chính sách| F[Thông báo hoặc mở trình duyệt theo thiết kế]
```

**Điểm 4/10 bảo mật, 6/10 ảnh hưởng.** Thiếu ràng buộc nội dung là khoảng trống cần kiểm tra. Bản nháp tắt toàn bộ JS và giới hạn cùng origin có thể làm trang hợp lệ không render hoặc chặn redirect cần thiết. Bộ lọc navigation không bảo đảm chặn toàn bộ subresource của trang.

**Phạm vi duyệt.** Thống kê URL và redirect thực tế. Cho JS theo nhu cầu tài liệu đã duyệt. Xác định xử lý liên kết ngoài. Có thể sửa riêng validate scheme và lỗi chung trước khi đổi chính sách nội dung. URL ebook thật còn thiếu nên chưa chốt allowlist.

**Điều kiện qua.** Ebook, terms và privacy mở đủ nội dung. Link ngoài, redirect, quay lại, mất mạng và URL không hợp lệ có hành vi rõ ràng.

### 3. Slack webhook trong app

**Đối chiếu** M1 Improper Credential Usage. MASVS-STORAGE-1 liên quan bảo vệ secret, MASVS-AUTH-1 liên quan xác thực dịch vụ thay thế. Bí mật dùng chung cần được giữ phía dịch vụ tin cậy. [MASVS-STORAGE-1](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-1/), [MASVS-AUTH-1](https://mas.owasp.org/MASVS/controls/MASVS-AUTH-1/)

**Bằng chứng và nguyên nhân.** Pipeline trước bản nháp đưa Slack webhook vào env build và `PrjEnv` đọc bằng dart-define. Lưu ở GitHub Secrets bảo vệ đầu vào CI, nhưng giá trị ứng dụng sử dụng có thể hiện diện trong artifact phân phối. Webhook là quyền gửi tới channel tương ứng. Chưa kiểm artifact đã phát hành để xác nhận có webhook thật. Đây khác Firebase API key vốn còn cần rules, hạn chế API và các kiểm soát dịch vụ phù hợp.

```mermaid
flowchart LR
    A[Mobile gửi feedback] --> B[Backend nhận theo chính sách guest hoặc user]
    B --> C[Validate và giới hạn tần suất]
    C --> D[Webhook lưu phía server]
    D --> E[Slack]
```

**Điểm 8/10 bảo mật nếu có secret thật, 8/10 ảnh hưởng.** Credential dùng chung trong bản phân phối có thể bị sử dụng ngoài app để làm nhiễu channel. Bản nháp xóa webhook khỏi release làm đứt luồng feedback và cảnh báo Slack khi chưa có backend thay thế.

**Phạm vi duyệt.** Thiết kế server relay và đầu ra lỗi tương thích UI trước khi đổi app. Hỗ trợ guest theo nghiệp vụ hiện có, kiểm soát tần suất và quyền riêng tư. Chuyển từng luồng, xác nhận hoạt động rồi phối hợp xoay webhook từng được phân phối. Đây là thay đổi tích hợp có kiến trúc mới.

**Điều kiện qua.** Feedback guest/user và crash routing hoạt động, mất mạng không báo gửi thành công giả, server không cho gửi payload tùy ý vượt chính sách.

### 4. Quyền Android và purpose string iOS

**Đối chiếu** M6 Inadequate Privacy Controls, M8 Security Misconfiguration, MASVS-PRIVACY-1 yêu cầu giới hạn truy cập tài nguyên nhạy cảm theo nhu cầu. [MASVS-PRIVACY-1](https://mas.owasp.org/MASVS/controls/MASVS-PRIVACY-1/)

**Bằng chứng và nguyên nhân.** Manifest flavor prod trước bản nháp còn `MANAGE_EXTERNAL_STORAGE`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `WRITE_INTERNAL_STORAGE`. Khai báo quyền không chứng minh quyền đã được OS cấp hoặc app đọc dữ liệu ngoài phạm vi. Hiệu lực từng quyền phụ thuộc OS, target và permission flow. iOS còn chuỗi mô tả always-location, nhưng chỉ một purpose string không tự cấp quyền vị trí nền.

```mermaid
flowchart LR
    A[Chọn ảnh hoặc xuất file] --> B[Picker và quyền tối thiểu cần thiết]
    B --> C[OS cho phép tài nguyên được chọn]
    C --> D[Hoàn thành thao tác]
```

**Điểm 4/10 bảo mật, 4/10 ảnh hưởng.** Quyền rộng làm tăng bề mặt truy cập nếu được cấp. Cần kiểm plugin, picker, chia sẻ và xuất file trước khi bỏ quyền để hỗ trợ OS thấp nhất.

**Phạm vi duyệt.** Loại quyền đã chứng minh không cần. Giữ quyền camera, microphone hoặc vị trí có nghiệp vụ cụ thể. Đối chiếu manifest merge và purpose strings bản localize.

### 5. Backup và lớp bảo vệ file

**Đối chiếu** M9 Insecure Data Storage, M6 Inadequate Privacy Controls, MASVS-STORAGE-2 về ngăn rò rỉ dữ liệu qua cơ chế phụ trợ. Android Auto Backup có thể bảo vệ bản sao bằng cơ chế tài khoản/thiết bị. Việc bật backup tự nó chưa chứng minh dữ liệu bị lộ. [MASVS-STORAGE-2](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-2/), [Android Auto Backup](https://developer.android.com/identity/data/autobackup)

**Bằng chứng và nguyên nhân.** Cấu hình cũ chưa phân loại loại file được backup. Bản nháp loại toàn bộ Android cloud backup/device transfer và toàn bộ iOS Documents. Điều này rộng hơn mục tiêu loại dữ liệu không nên phục hồi, có thể chạm file xuất và ledger guest.

```mermaid
flowchart LR
    A[Dữ liệu trên máy] --> B{Phân loại}
    B --> C[Secret và cache phiên]
    C --> D[Chính sách loại backup]
    B --> E[Ledger guest]
    E --> F[Giữ local và khuyến nghị đăng nhập dùng cloud]
    B --> G[Pending của tài khoản]
    G --> H[Chờ mạng rồi đối chiếu datetime để sync]
    B --> I[Sổ đã sync]
    I --> J[Đăng nhập đúng UID để tải cloud]
```

**Điểm 5/10 bảo mật có điều kiện, 9/10 ảnh hưởng.** Rủi ro bảo mật phụ thuộc dữ liệu nào đi vào backup và ai có quyền phục hồi. Hậu quả thay đổi chính sách có thể là mất đường phục hồi bản duy nhất. Đổi iOS file protection còn ảnh hưởng mở file khi máy khóa.

**Phạm vi đã chốt.** Phân loại và loại trừ secret/cache theo đường dẫn. Guest dùng local, khuyến nghị đăng nhập dùng cloud; pending chờ mạng và đồng bộ theo datetime. Kiểm foreground/background sau reboot và khi khóa máy. Nghiệm thu theo mục 5 ở đầu tài liệu; các đề xuất cũ về backup thủ công, phục hồi guest trên máy khác và export/import đã được thay thế.

### 6. Mã hóa Hive và migration

**Đối chiếu** M9 Insecure Data Storage, MASVS-STORAGE-1. MASVS-CRYPTO-2 áp dụng cho quản lý key nếu thêm mã hóa. Chưa có bằng chứng dùng thuật toán yếu để kết luận M10 từ mục này. [MASVS-STORAGE-1](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-1/), [MASVS-CRYPTO-2](https://mas.owasp.org/MASVS/controls/MASVS-CRYPTO-2/)

**Bằng chứng và nguyên nhân.** `TransactionLocalDataSource._openBox` mở Hive không truyền cipher. File chứa dữ liệu tài chính có thể đọc được khi có quyền truy cập file tương ứng. Sandbox và bảo vệ thiết bị vẫn là các lớp bảo vệ hiện hữu. Chưa có bằng chứng ứng dụng khác thông thường đọc được file private này.

```mermaid
flowchart LR
    A[Box cũ] --> B[Tạo bản sao được mã hóa]
    K[Key lưu qua cơ chế OS] --> B
    B --> C[Mở lại và đối chiếu dữ liệu]
    C -->|Đạt| D[Chuyển con trỏ đọc ghi]
    C -->|Lỗi| E[Giữ dữ liệu gốc và phục hồi]
    D --> F[Hoàn tất chính sách dọn bản cũ đã duyệt]
```

**Điểm 6/10 bảo mật khi file bị truy cập, 9/10 ảnh hưởng.** Ledger có mức nhạy cảm cao. Thêm cipher vào lệnh mở box không chuyển được dữ liệu cũ một cách an toàn. Key mất, không truy cập được hoặc không đi cùng dữ liệu khôi phục có thể làm mất khả năng đọc sổ.

**Phạm vi duyệt.** Thiết kế migration và phục hồi riêng trước khi code. Chốt key lifecycle, backup, downgrade, crash giữa bước, dung lượng và giao dịch tạo mới trong giai đoạn chuyển. Dùng thư viện chuẩn. Điều kiện lỗi phải giữ bản gốc và có đường phục hồi. Đây là mục có thay đổi định dạng lưu trữ lớn nhất.

### 7. Authorization Firestore

**Đối chiếu** M3 Insecure Authentication/Authorization, MASVS-AUTH-1. OWASP yêu cầu enforcement tại remote endpoint. Với rủi ro backend, tương ứng A01:2025 Broken Access Control. [MASVS-AUTH-1](https://mas.owasp.org/MASVS/controls/MASVS-AUTH-1/), [OWASP A01:2025](https://top10.owasp.org/2025/A01_2025-Broken_Access_Control/)

**Bằng chứng và nguyên nhân.** App dùng đường dẫn `users/{uid}/...` và kiểm phiên cục bộ. Bộ rules mới ở `security/firebase/firestore.rules` đã kiểm trong emulator. Chưa lấy rules đang deploy nên chưa thể tuyên bố production cho truy cập chéo tài khoản. Client guard không chứng minh backend authorization đã đúng.

```mermaid
flowchart LR
    A[Request có danh tính A] --> B{Server kiểm UID tài nguyên}
    B -->|UID A và đúng quyền| C[Cho phép thao tác]
    B -->|UID B hoặc thiếu quyền| D[Từ chối]
    C --> E[Kiểm ràng buộc nghiệp vụ cần thiết]
```

**Điểm thực tế chưa xác định. Kịch bản rules cho truy cập chéo UID là 9/10. Ảnh hưởng thay rules là 8/10.** Hậu quả có thể là đọc, sửa hoặc xóa ledger tài khoản khác. Thay rules toàn cục có thể chặn app cũ hoặc dịch vụ có hợp đồng khác.

**Phạm vi duyệt.** Đọc rules production và inventory client trước. Hợp nhất quy tắc ownership, không thay toàn bộ bằng bản emulator. Bản nháp hiện chưa bảo vệ server-side kỳ đối soát hoặc tính đầy đủ của hai vế đầu tư. Test owner qua không có nghĩa mọi invariant tài chính đã được server enforce. `hasVip` là công tắc miễn phí theo nghiệp vụ hiện tại, không tự coi thành paid entitlement. Backend dùng Admin SDK cần kiểm quyền trong dịch vụ riêng.

**Điều kiện qua.** Rules âm/dương, app cũ, owner deletion, pending writes, dữ liệu lịch sử và nghiệp vụ tài chính trên staging đều đạt trước triển khai.

### 8. Supply chain, signing và log

**8a — M2 Inadequate Supply Chain Security.** MASVS-CODE-3 liên quan dependency có lỗ hổng đã biết. Tag action có thể đổi và lockfile không được theo dõi làm phiên bản resolve kém tái lập. Đây là khoảng trống kiểm soát, chưa chứng minh có package độc hại hoặc CVE cụ thể. Ghim SHA và lockfile chỉ giảm một phần rủi ro. Điểm bảo mật 5/10 tiềm tàng, ảnh hưởng 3/10. Duyệt riêng ghim phiên bản và automated update PR, kiểm Linux/macOS trước merge. [MASVS-CODE-3](https://mas.owasp.org/MASVS/controls/MASVS-CODE-3/)

**8b — M8 Security Misconfiguration.** Gradle trước bản nháp fallback sang debug signing khi thiếu upload key. Xác nhận cấu hình fallback, chưa chứng minh artifact debug-signed từng được phân phối. Chữ ký debug không đủ bảo đảm quản trị khóa release. Bản nháp để artifact unsigned khi thiếu key có thể thay đổi khả năng cài đặt/test local. Điểm bảo mật 4/10 có điều kiện, ảnh hưởng 5/10. Duyệt hợp đồng compile check, local testing và distribution signing riêng.

**8c — M6 và M9.** Source trước bản nháp ghi prompt, phản hồi AI và số tiền qua `.Log()`. Cần kiểm logger enable, retention và nơi thu thập để biết mức lộ thực tế. Nội dung log có thể chứa dữ liệu tài chính hoặc ghi chú cá nhân. Điểm bảo mật 6/10 khi log nội dung thật, ảnh hưởng 2/10. Xóa/redact nội dung nhạy cảm và giữ loại sự kiện, mã lỗi cùng trace identifier phù hợp là thay đổi nhỏ. [MASVS-STORAGE-2](https://mas.owasp.org/MASVS/controls/MASVS-STORAGE-2/)

```mermaid
flowchart LR
    A[Dependency và Actions đã cố định] --> B[Build kiểm tra]
    B --> C[Ký bằng key release ở bước phân phối]
    C --> D[Ứng dụng]
    D --> E[Log sự kiện đã loại dữ liệu nhạy cảm]
```

### Phương án duyệt giảm nguy cơ hồi quy

1. Duyệt từng phần 8c và kiểm soát CI trong 8a trước. Giữ thống kê/mã lỗi cần chẩn đoán, chạy resolve trên CI đa nền tảng.
2. Duyệt từng thay đổi TLS và permission sau inventory endpoint/plugin. Tách retry 403 khỏi quyết định TLS.
3. WebView chờ URL/nội dung thật. Slack chờ chuyển tiếp server có hợp đồng và test end-to-end.
4. Backup và Hive đi cùng thiết kế phục hồi. Chỉ mục 6 là migration riêng có bằng chứng bảo toàn dữ liệu trước khi chuyển.
5. Firestore rules cần bằng chứng production và staging. Không dùng điểm 9 có điều kiện làm kết luận production đang bị truy cập trái phép.

Các sơ đồ là luồng minh họa cho việc duyệt, không xác nhận những đường đề xuất đã triển khai. Các kết quả test ở phần trước là checkpoint được ghi lại. Lần cập nhật đánh giá này chỉ sửa tài liệu, chưa chạy lại test native hoặc khẳng định toàn bộ OWASP đã đạt.
