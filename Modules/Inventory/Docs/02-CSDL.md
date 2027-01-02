# Tuần 2 · Thiết kế dữ liệu, màn hình và tích hợp

**Phương án của nhóm** gồm 24 bảng theo mục 3 của kế hoạch phân công. Đề WHS yêu cầu hành vi nghiệp vụ. Số bảng vật lý còn có thể thay đổi sau khi chốt dữ liệu dùng chung. [ERD và từ điển trường](ERD.html) được dựng từ cùng danh sách khóa và cột với [mô hình SQL](Schema.sql).

| Nhóm bảng (bỏ tiền tố inv_) | Quan hệ và trách nhiệm |
|---|---|
| categories, products, warehouses, warehouse_locations | Khánh. Một nhóm có nhiều sản phẩm, một kho có nhiều vị trí. SKU và đơn vị gốc đối chiếu nguồn ERP trước khi chọn chủ dữ liệu. |
| product_batches, product_serials, inventories, stock_movements | Khánh. Lô và serial theo hàng. Mỗi vị thế tồn có nhiều biến động. Dùng event_key và leg để định danh từng bút toán. |
| stock_receipts, stock_receipt_details, stock_transfers, stock_transfer_details, stock_returns | Khánh. Mỗi phiếu nhập hoặc chuyển có nhiều dòng. Phiếu trả thử có một dòng tham chiếu dòng xuất khi xác minh được. |
| reservations, reservation_details, stock_issues, stock_issue_details | Toàn. Một dòng giữ có thể cấp nhiều lần. Lượng còn giữ bằng held trừ released và issued. |
| stock_counts, stock_count_details, stock_adjustments | Thái Dương. Một đợt có nhiều dòng đếm. Chỉ lần đếm cuối đã đối soát mới được phép điều chỉnh. |
| demand_forecasts, forecast_results, anomaly_detections, anomaly_alerts | Toàn và Thái Dương. Yêu cầu gắn phiên bản nguồn và mô hình, một lần chạy có nhiều kết quả. Trạng thái hết hiệu lực khi quyền hoặc nguồn thay đổi. |

## Quy ước và giới hạn

- Mỗi bảng có id, scope và version. Khóa ngoại ghép scope ngăn tham chiếu chéo đơn vị. Scope giả lập đơn vị trong thử nghiệm, khi tích hợp lấy từ phiên và quyền thực tế. Bảng users của lõi chưa có trường tổ chức trong migration khởi tạo được kiểm tra. Không tin scope hoặc actor từ trình duyệt.
- Dùng số nguyên theo đơn vị cơ sở nhỏ nhất trong bản thử. Ví dụ một thùng 12 cái ghi factor 12 và lượng cơ sở bằng số thùng nhân 12. Tách lượng gốc và hệ số quy đổi đã chốt khi tích hợp. Ngày giờ chuỗi ISO 8601 UTC cùng độ chính xác, hiển thị theo kho. Số lẻ, đơn vị và cách làm tròn chờ duyệt.
- Khóa vị thế gồm scope, vị trí, sản phẩm và tracking_key chuẩn hóa. Dùng NONE khi không theo dõi, ghép định danh lô và serial nếu có. Dịch vụ cần kiểm tra khóa này khớp lô, sản phẩm, serial, vị trí và kho. Thiết kế thử chọn duy nhất serial theo SKU trong đơn vị và chặn âm tồn. Đây là giả định thử, phải xác nhận tại G0.
- View inv_available tính on_hand − reserved − blocked. Không cộng hàng đang đi. Khi gửi 4, ghi −4 thực tế và +4 đang đi. Nhận 3 ghi +3 thực tế và −3 đang đi. Còn 1 chờ đối soát, disputed là phần của lượng chưa nhận.
- Dùng chỉ mục inv_history để tra theo vị thế, mốc hiệu lực và id. Dùng inv_trace khi truy theo chứng từ. Tái lập riêng tổng delta_hand, delta_reserved, delta_blocked theo từng vị thế và delta_transit theo dòng chuyển, kể cả số dư đầu kỳ có chứng từ.
- Chỉ số dư tổng hợp được cập nhật trong giao dịch ghi sổ. Sổ chỉ ghi thêm, đảo bằng reversal_id. Trước khi triển khai thật cần khóa quyền sửa sổ, thêm audit bất biến cho từng quyết định, chống hai điều chỉnh của cùng dòng qua hai lần đếm và kiểm tra tổng trả không vượt lượng xuất. SQL thử chưa tự động cập nhật số dư.
- SQLite STRICT phục vụ kiểm tra thiết kế độc lập. Khi G0 được duyệt, chuyển sang Laravel Schema Builder, thêm provider loadMigrationsFrom, dùng kiểu số chính xác và timestamp phù hợp. Kiểm tra lần lượt MySQL, PostgreSQL, SQL Server trên DB trống và DB nâng cấp đã sao lưu. Không dùng SQL thử làm migration ERP.

## Hợp đồng API dự kiến

Tiền tố /modules/inventory. Chỉ ví dụ của lớp hiện hoạt động trong mã nguồn. Khi triển khai, dùng web, auth, CSRF cho yêu cầu ghi, module.active, access Inventory và quyền đối với từng kho, bản ghi.

| MF | Màn hình và phương thức | Dữ liệu chính → phản hồi |
|---|---|---|
| 01 | Nhập kho · POST receipts/{id}/confirm | PO, dòng hàng, vị trí, thực nhận, đạt, loại, lô → mã biến động, lượng được nhận |
| 02 | Giữ và xuất · POST reservations rồi POST issues/{id}/confirm | Đơn bán, lượng giữ, dòng giữ, lượng xuất → đã giữ, đã xuất, còn giữ |
| 03 | Chuyển kho · POST transfers/{id}/dispatch và POST transfers/{id}/receive | Nguồn, đích, số gửi và nhận → lượng trên đường, đối soát |
| 04 | Kiểm kê · POST counts/{id}/lines và POST adjustments/{id}/approve | Số đếm, phiên bản, lý do → chênh lệch đã duyệt, mã ghi sổ |
| 05 | Truy vết và trả · GET trace và POST returns | Serial, dòng xuất, lý do, kiểm tra → lịch sử và phân loại |
| 06, 07 | Dự báo, cảnh báo · POST forecasts hoặc POST detections, GET jobs/{id} | Phạm vi và cutoff → HTTP 202, mã job và trạng thái theo quyền |

Mỗi lệnh ghi kèm source_ref, source_version, expected_version và request_key. Ví dụ xác nhận dòng nhận hàng sau khi chọn phiếu PN01.

~~~json
{"source_ref":"PO01","source_version":1,"expected_version":1,"request_key":"PN01-confirm-1","lines":[{"line_no":1,"sku":"SP01","location":"K1","uom":"cái","received":10,"accepted":9,"rejected":1}]}
~~~

Máy chủ kiểm quyền, giải quyết mã nguồn, kiểm tra khóa chống trùng và so payload_hash. Cùng khóa cùng nội dung trả kết quả đã ghi. Cùng khóa khác nội dung hoặc sai version trả 409. Trong transaction, khóa số dư theo thứ tự cố định, đọc lại phiên bản, ghi sổ, cập nhật số dư và trạng thái cùng audit. Nếu một bước lỗi thì hoàn tác toàn bộ. Chỉ gửi sự kiện sau commit. Không đủ quyền trả 403 hoặc 404 để bảo vệ hồ sơ, dữ liệu sai trả 422. Nguồn ngoài chưa xác nhận giữ trạng thái chờ đối soát.

## Xem thử giao diện

1. Mở [Inventory.html](Inventory.html). Tám mã hàng có tổng 411 cái, đang giữ 138, khóa 17, khả dụng 256. Gõ “ban phim” ra hai mã, chọn Kho Bắc Ninh còn một. Nhấn tên sản phẩm để xem vị trí, lô và phép tính.
2. Nhập kho nhận 10 đạt 9, tồn mẫu của BP-084 tăng dự kiến từ 120 lên 129. Chuyển 4 nhận 3 còn 1 đang đi. Kiểm kê xuất 3 rồi đếm 116 trên số sổ 120 sẽ lệch −1.
3. Đổi vai trò để xem menu mô phỏng. Ngưỡng sắp hết 1–10 chỉ dùng minh họa. Hai màn hình AI hiển thị điều kiện dữ liệu. Không có kết nối tới máy chủ, không cập nhật tồn, không ghi chứng từ hay chạy mô hình.
