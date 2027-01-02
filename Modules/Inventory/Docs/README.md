# Phân hệ tồn kho · Khánh · Tuần 1–2

| Tuần | Việc được giao | Sản phẩm |
|---|---|---|
| 1 | Khởi tạo dự án và GitHub | [Thiết lập trên máy nhóm](../REPOSITORY_SETUP.md) và [khai báo thay đổi](../CUSTOMIZATION.md) |
| 1 | Phân tích tổng thể | [Ma trận 7 luồng, quyền, 3 sơ đồ quy trình và câu hỏi G0](01-Pham-vi.md) |
| 2 | Thiết kế ERD | [5 sơ đồ, tra cứu chi tiết 24 bảng](ERD.html) |
| 2 | Thiết kế database | [Quy ước và API](02-CSDL.md), [lược đồ thử](Schema.sql), [kiểm tra](KiemTra.py), [gỡ mô hình thử](Rollback.sql) |
| 2 | Giao diện chung | [Mở bản mẫu 12 mục](Inventory.html) |

Mở hai trang HTML từ thư mục đã giải nén bằng trình duyệt. Có thể in ERD thành 5 trang ngang. Đọc sơ đồ quy trình trong Markdown bằng GitHub hoặc trình xem hỗ trợ Mermaid.

## Kết quả đã thử

- SQLite 3.55.0 trong RAM, 16 kiểm tra đạt. Có thể chạy lại bằng `python KiemTra.py` tại thư mục này nếu Python dùng SQLite từ 3.37. Python chỉ là công cụ thử. Rollback.sql xóa bảng thử, không chạy trên dữ liệu đang sử dụng.
- Qt WebEngine ở bề rộng 390 và 1.366 px. Đã kiểm tra chuyển 12 mục giao diện, phản hồi khi nhập số âm, mở 5 sơ đồ với 24 mục từ điển, chiều rộng trang không vượt khung. Đã thử lọc, mở hộp chi tiết, tính số liệu và đổi vai trò. Bảng và sơ đồ rộng có cuộn ngang riêng.
- Chưa chạy Docker, Laravel, xác thực thật, tranh chấp đồng thời hoặc ba hệ quản trị đích. Chưa triển khai AI. [Đề gốc](../REQUIREMENTS.md) là căn cứ nghiệm thu.

### Kết quả chạy SQL trong RAM

~~~text
Đạt | Tạo đủ bảng
Đạt | Khả dụng bằng 9 − 2 − 1
Đạt | Chặn vị trí khác đơn vị
Đạt | Chặn trùng vị thế
Đạt | Chặn yêu cầu nhập lặp
Đạt | Chặn lệch tổng kiểm nhận
Đạt | Chặn trùng bút toán
Đạt | Chặn giữ vượt lượng sử dụng
Đạt | Thiếu nguồn phải cách ly
Đạt | Chặn nhận cộng chênh vượt lượng gửi
Đạt | Tổng hàng tại hai kho và đang đi
Đạt | Tái lập 3 thành phần số dư từ sổ
Đạt | Hoàn tác giao dịch thử
Đạt | Toàn vẹn tham chiếu
Đạt | Gỡ bảng trên DB thử
Đạt | Dựng lại trên DB trống
~~~
