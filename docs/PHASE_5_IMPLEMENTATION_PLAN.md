# Kế hoạch phase 5

Người dùng đã duyệt hướng triển khai ngày 20/12/2026. Phạm vi là kiểm soát composition root và loại bỏ các phụ thuộc controller giữa feature.

## Composition root

Giữ đăng ký DI trong `lib/core/di/di.dart` của từng package và bootstrap của App Shell. Một page, route hoặc binding được resolve controller của chính màn hình tại một điểm tạo duy nhất. Không resolve trong `build()` có thể chạy lại nhiều lần, trong widget con, controller, mixin, repository hoặc domain service.

Page nhận các giá trị từ controller rồi truyền qua constructor cho widget. Với sheet, caller truyền controller hoặc các callback cần thiết. Widget sheet không tự tìm controller bằng `getIt` hoặc `Get.find`. Không dùng `Get.isRegistered` làm cơ chế chọn dependency.

## Các đợt triển khai

1. Lập bảng từng điểm `getIt` và `Get.find`, ghi nơi sở hữu dependency, vòng đời và caller. Đánh dấu composition root hợp lệ trước khi sửa.
2. Rà soát Profile và currency picker. Chuyển việc tạo `CurrencySelectionController` về điểm mở sheet được xác định rõ. Kiểm tra mở lại, rebuild, đổi tài khoản và hủy sheet.
3. Thay các lời gọi controller khác feature trong Transaction, Wallet và Budget bằng repository interface hoặc Provider có sẵn. Chỉ mở rộng hợp đồng khi có nhu cầu nghiệp vụ cụ thể.
4. Rà soát Report và các service. Truyền dependency bằng constructor. Nếu quá năm dependency, tách một trách nhiệm độc lập thành lớp được inject. Không tạo object chỉ để gom các dependency không liên quan.
5. Rà soát Bridge. Giữ việc biết các controller cụ thể tại gateway này. Resolve có kiểu và có vòng đời xác định. Không dùng tag hoặc tên chuỗi để định tuyến dependency.

## Điều kiện nghiệm thu

- Không thay đổi hành vi tài chính, route công khai hoặc định dạng Hive trong đợt DI.
- Test khởi tạo lớp trực tiếp bằng fake, không đăng ký service locator.
- Kiểm tra rebuild không tạo thêm controller hoặc subscription.
- Kiểm tra đóng/mở sheet, đăng xuất trong khi sheet đang mở và A chuyển sang B.
- Sinh lại DI, analyzer sạch và chạy test của caller cùng các package liên quan.
- Mỗi đợt có danh sách điểm resolve trước/sau, test và diff riêng để duyệt.

Các sửa chữa cần thiết để ngăn lỗi dữ liệu trong phase 1–3 được kiểm tra riêng. Kế hoạch này không cho phép tự động di chuyển tất cả điểm resolve sang page.

## Trạng thái triển khai

Đã bỏ resolve trong build của bộ chọn tiền tệ. Controller được truyền qua constructor từ các lớp được tạo bởi DI. ProfileSettingsActions dùng ProfileDeviceActions để giữ mỗi constructor trong giới hạn năm dependency. ReportController dùng ReportOverviewQueries, ReportChartQueries và ReportAdviceAccess, còn năm dependency và không tự gọi getIt.

Các điểm resolve còn lại trong Transaction, Quick Edit và các phụ thuộc controller giữa feature chưa được coi là đã hoàn tất. Vòng đời client Firestore khi kết thúc phiên đang chờ người dùng chốt. Các đợt tiếp theo phải thống nhất việc hủy subscription và tạo lại controller với vòng đời đó.
