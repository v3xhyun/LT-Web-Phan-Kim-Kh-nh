# Inventory · Thiết kế tuần 1 và 2

**Khánh (TV1) · 012012103107-ca2 · WHS-T01 và WHS-T02**

Phần việc theo phân công gồm chuẩn bị dự án, quy trình Git, phân tích tổng thể, ERD, thiết kế cơ sở dữ liệu và giao diện chung. [Mục lục](Docs/README.md) dẫn đến từng sản phẩm. Trạng thái G0 đang chờ duyệt.

| Thành phần | Phạm vi và tác động |
|---|---|
| Nguồn và mã | [Ma trận 7 luồng](Docs/01-Pham-vi.md) ánh xạ FR, MF, AC, RQ và nguồn ở mục 11–13 của [đề Inventory](REQUIREMENTS.md). |
| Lõi ERP.Core | Giữ nguyên 7 tệp gốc. Không thay app, Docker, dependency, middleware, route, bảng training hay quyền hệ thống. |
| Đường dẫn | GET /modules/inventory (modules.inventory.index) chuyển tới /modules/inventory/examples. Các API ở [thiết kế](Docs/02-CSDL.md) là đề xuất. |
| Dữ liệu | Nhóm chọn mô hình 24 bảng để phối hợp. Chỉ chạy thử độc lập trên SQLite. Chưa tạo migration cho ERP, chưa chuyển dữ liệu cũ. |
| Quyền và kiểm soát | Tổ chức, kho, bản ghi và hành động được xác minh tại máy chủ. Ghi người thao tác, thời điểm, trước/sau, mã nguồn, phiên bản, lý do và khóa chống trùng. |
| Tích hợp | Purchase, Sales, POS, Ecommerce, Manufacturing giữ hồ sơ nguồn. Inventory ghi sổ theo dòng được xác nhận. Lỗi nguồn giữ yêu cầu chờ đối soát. |
| Tác vụ | Chưa thêm job. Thiết kế dự kiến kiểm quyền trước khi tạo, trong worker và trước công bố. Timeout, retry và ngân sách phần cứng chờ duyệt. |
| AI | Hai đề xuất riêng. Dữ liệu, nhãn, mô hình và tiêu chí ở cuối ma trận. Chưa có checkpoint hoặc kết quả đo. |
| Triển khai | Mở HTML cục bộ, chạy thử SQL trong RAM. Không có biến môi trường mới cho ERP. Khi cần hoàn tác tài liệu, revert commit của bản vá trên nhánh nhóm. |
| Review | Khánh tập hợp kết quả. Chưa có phê duyệt G0 hoặc PR mới trên GitHub. |

Đối chiếu [hướng dẫn custom](../../CUSTOMIZATION_GUIDE.md), [chuẩn AI](../../AI_REQUIREMENTS_STANDARD.md), [nguồn](../../REFERENCE_SOURCES.md), [hiện trạng](../../IMPLEMENTATION_AUDIT.md) và [ví dụ](Examples/README.md) khi đặt module dưới gốc ERP.Core.
