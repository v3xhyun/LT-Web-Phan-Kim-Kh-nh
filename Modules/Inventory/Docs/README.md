# Phân hệ tồn kho · Khánh · Tuần 1–2

| Tuần | Việc được giao | Sản phẩm |
|---|---|---|
| 1 | Khởi tạo dự án và GitHub | [Thiết lập trên máy nhóm](../REPOSITORY_SETUP.md) và [khai báo thay đổi](../CUSTOMIZATION.md) |
| 1 | Phân tích tổng thể | [Ma trận 7 luồng, quyền, 3 sơ đồ quy trình và câu hỏi G0](01-Pham-vi.md) |
| 2 | Thiết kế ERD | [Sơ đồ tổng thể và chi tiết (PDF)](ERD.pdf) · [Bản chỉnh sửa (Draw.io)](ERD.drawio) · [Tra cứu 24 bảng (HTML)](ERD.html) |
| 2 | Thiết kế database | [Quy ước và API](02-CSDL.md), [lược đồ thử](Schema.sql), [kiểm tra](KiemTra.py), [gỡ mô hình thử](Rollback.sql) |
| 2 | Giao diện chung | [Mở bản mẫu 12 mục](Inventory.html) |

## Hướng dẫn xem sơ đồ ERD

Sơ đồ cơ sở dữ liệu phân hệ Inventory gồm 24 bảng, 300 trường dữ liệu và 41 quan hệ khóa ngoại.

| Định dạng | Mục đích sử dụng |
|---|---|
| [ERD.pdf](ERD.pdf) | Xem và in sơ đồ gồm 6 trang A3 ngang |
| [ERD.drawio](ERD.drawio) | Xem và chỉnh sửa sơ đồ bằng Draw.io |
| [ERD.html](ERD.html) | Tra cứu 5 sơ đồ và thông tin chi tiết 24 bảng |

### Cấu trúc sơ đồ PDF và Draw.io

- Trang 01 – Tổng quan quan hệ giữa 24 bảng.
- Trang 02 – Danh mục và tồn kho.
- Trang 03 – Nhập kho, chuyển kho và trả hàng.
- Trang 04 – Giữ hàng và xuất kho.
- Trang 05 – Kiểm kê và điều chỉnh tồn.
- Trang 06 – Dự báo nhu cầu và phát hiện bất thường.

Mở các tệp HTML bằng trình duyệt sau khi giải nén.
Đọc sơ đồ quy trình trong Markdown bằng GitHub hoặc trình xem hỗ trợ Mermaid.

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
