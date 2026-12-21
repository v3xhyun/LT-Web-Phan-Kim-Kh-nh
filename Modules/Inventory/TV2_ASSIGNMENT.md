# Phân công TV-2 — Toàn

Tài liệu căn cứ: `Inventory Web.docx` (bảng phân công đã chỉnh sửa). Dùng bản này thay cho kế hoạch cũ khi xác định phần việc TV-2. Người dùng là TV-2; tên trong tài liệu phân công là Toàn.

## Vai trò và phạm vi

- Vai trò chuyên môn: Thành viên phụ trách đặt giữ, xuất kho và AI dự báo nhu cầu.
- Luồng chính: `WHS-MF-02` — Đặt giữ và xuất hàng theo yêu cầu; `WHS-MF-06` — Dự báo nhu cầu đa SKU/kho có khoảng bất định.
- Phối hợp: xử lý hàng trả liên quan phiếu xuất; phối hợp thiết kế DB chung; kiểm thử và viết tài liệu phần phụ trách.
- Bảng dự kiến: `reservations`, `reservation_details`, `stock_issues`, `stock_issue_details`, `demand_forecasts`, `forecast_results`.
- Nhánh đã dùng trong repo: `feature/inventory-outbound-(TV2)`. Quy trình push/PR phải theo hướng dẫn nhóm; Leader là người tích hợp repo gốc.

## Tuần 1 — Phân tích xuất kho, khảo sát dữ liệu dự báo

- Đọc và thực hành code mẫu trong `Modules/Inventory/Examples`.
- Thực hành kiểm tra số lượng hàng khả dụng bằng dữ liệu mẫu.
- Phân tích nghiệp vụ đặt giữ và xuất; xác định input, output, trạng thái phiếu.
- Phân tích thiếu hàng, tranh chấp số lượng khi nhiều yêu cầu chạy đồng thời.
- Vẽ sơ đồ quy trình đặt giữ và xuất kho.
- Phân tích WHS-FR-06/WHS-MF-06; khảo sát nguồn dữ liệu và quyền sử dụng cho dự báo.
- Đầu ra: phân tích nghiệp vụ, sơ đồ, khảo sát dữ liệu và danh sách vấn đề cần xác nhận G0.

## Tuần 2 — Thiết kế DB/UI và chuẩn bị dữ liệu AI

- Thiết kế dữ liệu yêu cầu đặt giữ và chi tiết đặt giữ.
- Thiết kế phiếu xuất kho và chi tiết phiếu xuất.
- Thiết kế dữ liệu phục vụ dự báo nhu cầu.
- Thiết kế UI danh sách phiếu xuất, tạo/xác nhận yêu cầu đặt giữ và xuất kho.
- Chuẩn bị, làm sạch dữ liệu dự báo.
- Xây dựng phương án chia train/validation/test theo thời gian.
- Đầu ra: thiết kế DB/UI, tài liệu nguồn/schema dữ liệu AI và hồ sơ kiểm tra dữ liệu G1.

## Tuần 3 — Đặt giữ, xuất kho và mô hình đối chứng

- Lập trình kiểm tra hàng khả dụng.
- Lập trình tạo yêu cầu và xác nhận lượng đặt giữ.
- Lập trình tạo phiếu xuất, xác nhận xuất và giải phóng lượng giữ.
- Xử lý nhiều yêu cầu đặt giữ đồng thời.
- Kiểm thử WHS-MF-02.
- Xây dựng baseline/mô hình đối chứng cho AI dự báo, chỉ sau khi đáp ứng điều kiện G0 và G1.
- Đầu ra: chức năng đặt giữ/xuất kho, kiểm thử và kết quả baseline nếu đủ điều kiện.

## Tuần 4 — Hoàn thiện xuất kho và huấn luyện AI

- Hoàn thiện chức năng đặt giữ/xuất; xử lý ngoại lệ khi xuất.
- Liên kết phiếu trả hàng với đơn hàng và phiếu xuất gốc khi phù hợp.
- Xây dựng và huấn luyện model dự báo trên dữ liệu đủ điều kiện.
- Dự báo horizon 4, 8, 12 tuần.
- Đánh giá theo chỉ số đã chốt; so sánh baseline; thực hiện ablation.
- Lưu phiên bản model/checkpoint và kết quả đánh giá.
- Đầu ra: mã train, checkpoint, báo cáo so sánh/đánh giá, cấu hình thực nghiệm và hồ sơ G2.

## Tuần 5 — Tích hợp và kiểm thử AI dự báo

- Chỉ tích hợp model sau khi đạt gate G2.
- Xây dựng UI hiển thị dự báo, khoảng dự báo và độ bất định.
- Cho phép người dùng chấp nhận/từ chối đề xuất.
- Xử lý thiếu dữ liệu và model không hoạt động.
- Kiểm tra trường hợp hết hàng, SKU mới và lượng bán bất thường.
- Thực hiện ít nhất 30 ca kiểm thử tích hợp AI dự báo; phân tích lỗi model.
- Đầu ra: AI dự báo được tích hợp, báo cáo kiểm thử và danh sách lỗi/khắc phục.

## Tuần 6 — Sửa lỗi, tài liệu và demo

- Kiểm thử lại đặt giữ/xuất và xử lý đồng thời.
- Rà soát, sửa lỗi chức năng phụ trách.
- Hoàn thiện tài liệu AI: dữ liệu, phương pháp huấn luyện, kết quả đánh giá.
- Phân tích ít nhất 20 lỗi thực tế của model.
- Chuẩn bị nội dung trình bày và demo đặt giữ, xuất kho, AI dự báo.
- Đầu ra: tài liệu hoàn chỉnh, lỗi đã xử lý, phần demo và đóng góp vào hồ sơ nghiệm thu G4.

## Quy tắc kỹ thuật xuyên suốt

- Kiểm tra quyền tại server; dùng dữ liệu/snapshot từ nguồn có quyền.
- Đặt giữ và xuất là hai bước riêng; dùng transaction/atomic update, version check và idempotency để tránh oversell, conflict và tác dụng lặp.
- Không cập nhật số dư tồn trực tiếp; giao dịch xác nhận phải truy về chứng từ nguồn và được audit.
- Forecast dùng SKU–kho–tuần; phân biệt bán quan sát với nhu cầu bị censor do hết hàng; output có quantile/uncertainty và cho phép abstain khi thiếu căn cứ.
- Chia dữ liệu theo thời gian, dùng rolling-origin folds và giữ holdout cuối; không dùng dữ liệu tổng hợp làm toàn bộ test để tuyên bố đạt.
- AI tự huấn luyện/fine-tune nội bộ, có code/checkpoint/baseline/ablation/metric; không thay bằng API bên thứ ba hoặc model tải về chạy nguyên trạng.
- Không tự đặt policy còn bỏ ngỏ (tồn âm, backorder, duyệt, lot/serial, UoM, retention); chốt với nhóm/chủ nghiệp vụ tại G0 trước khi hiện thực.
