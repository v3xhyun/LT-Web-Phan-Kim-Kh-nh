# Tuần 1 · Phân tích tổng thể

Khánh · Nhóm trưởng · Inventory · Ca 2

Kho cần trả lời ba câu hỏi cho từng SKU, vị trí và lô. Đang có bao nhiêu hàng? Bao nhiêu có thể cấp cho đơn mới? Chứng từ nào đã làm số dư thay đổi?

**Ví dụ xuyên suốt.** Lô L01 có 120 bàn phím, đang giữ 25 và cách ly 5. Có thể cấp 90 chiếc. Nếu xuất 3 chiếc từ phần đã giữ, tồn thực tế còn 117, giữ còn 22, khả dụng vẫn là 90. Trừ 3 lần nữa khỏi khả dụng sẽ làm mất hàng trên sổ.

## Trách nhiệm và quyền dự kiến

| Tác nhân | Thao tác cần thiết | Giới hạn kiểm tra ở máy chủ |
|---|---|---|
| Nhân viên nghiệp vụ | Tra cứu khả dụng và yêu cầu nhận, giữ, xuất theo đơn | Đúng đơn vị, kho và hồ sơ nguồn được cấp. Không tự duyệt chênh lệch. |
| Thủ kho | Kiểm nhận, xác nhận xuất, gửi hoặc nhận chuyển, ghi số đếm, tiếp nhận hàng trả | Chỉ thao tác tại đầu kho được cấp. Tách quyền gửi khỏi quyền nhận. |
| Quản lý kho | Xem lịch sử, duyệt chênh lệch, quyết định xử lý hàng trả | Bắt buộc lý do và phiên bản hiện hành. Phạm vi phê duyệt chi tiết chờ G0. |
| Nhân viên kế hoạch, người đối soát | Xem dự báo hoặc cảnh báo theo nhiệm vụ | Kiểm lại quyền của hồ sơ nguồn, kể cả khi tải kết quả hoặc quyết định. |

Vòng đời phiếu đi từ nháp tới chờ xử lý rồi hoàn tất. Hủy trước khi hoàn tất phải có lý do. Sau khi ghi sổ, chỉnh sai bằng chứng từ liên kết bản gốc. Đợt kiểm kê đi qua lập đợt, đếm, duyệt và điều chỉnh. Quyền mở module chưa đủ để sửa một phiếu.

## Ma trận yêu cầu và nghiệm thu

Các số dưới đây là dữ liệu kiểm tra dự kiến. Cột cuối dẫn tới hành vi tham khảo ở mục 11 và 13 của đề. Quy tắc toàn vẹn và ngưỡng AI theo ERP.Core.

| Chủ trì | Truy vết | Dữ kiện và kết quả cần chứng minh | Nguồn |
|---|---|---|---|
| Khánh | WHS-FR-01 → WHS-MF-01 → WHS-AC-01 · WHS-RQ-CORE-01 | Nhận 10, loại 1. Xác nhận cùng mã hai lần chỉ tăng 9. Chặn serial trùng và chuyển duyệt khi vượt dung sai. | [Odoo 18 · Nhận hàng](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/inventory/shipping_receiving/daily_operations/receipts_delivery_one_step.html) |
| Toàn | WHS-FR-02 → WHS-MF-02 → WHS-AC-02 · WHS-RQ-CORE-02 | Hai đơn cùng đòi giữ 4 khi còn 5. Tổng giữ tối đa 5. Xuất lặp cùng mã không trừ thêm. | [Odoo 18 · Đặt giữ](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/inventory/shipping_receiving/reservation_methods/at_confirmation.html) |
| Khánh | WHS-FR-03 → WHS-MF-03 → WHS-AC-03 · WHS-RQ-CORE-03 | Kho A có 10, gửi 4 thì A còn 6, đang đi 4. B nhận 3 thì 1 chờ đối soát. Tổng vẫn là 10. | [Odoo 18 · Chuyển theo đợt](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/barcode/operations/process_transfers.html) |
| Thái Dương | WHS-FR-04 → WHS-MF-04 → WHS-AC-04 · WHS-RQ-CORE-04 | Số sổ 20, xuất 3 trước đếm, đếm được 16. Chênh −1, chỉ ghi khi quản lý duyệt. | [Odoo 18 · Kiểm kê](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/inventory/warehouses_storage/inventory_management/count_products.html) |
| Khánh | WHS-FR-05 → WHS-MF-05 → WHS-AC-05 · WHS-RQ-CORE-05 | Tra serial đã bán về phiếu nhập, chuyển, xuất và trả. Hàng cách ly không cấp cho đơn mới. | [Odoo 18 · Truy vết](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/inventory/product_management/product_tracking.html) |
| Toàn | WHS-FR-06 → WHS-MF-06 → WHS-AC-06 · WHS-AI-01-RQ-01..10 | Dự báo theo SKU và kho cho 4, 8, 12 tuần, kèm P10/P50/P90. Thiếu dữ kiện phải nêu lý do. Không tự tạo đơn mua. | [Dynamics 365 · Dự báo](https://learn.microsoft.com/en-us/dynamics365/supply-chain/demand-planning/forecast-algorithm-types) |
| Thái Dương | WHS-FR-07 → WHS-MF-07 → WHS-AC-07 · WHS-AI-02-RQ-01..10 | Cảnh báo có điểm, giai đoạn, chỉ tiêu lệch và chứng từ. Mở việc đối soát, không tự sửa tồn hay kết luận gian lận. | [Power BI · Bất thường](https://learn.microsoft.com/en-us/power-bi/visuals/power-bi-visualization-anomaly-detection) |

## Ba luồng Khánh phụ trách

### Nhận hàng · WHS-MF-01

~~~mermaid
flowchart TD
 A["Đọc đơn mua, phiên bản và kho nhận"] --> B["Đếm, kiểm lô, serial và đơn vị"]
 B --> C{"Serial đã tồn tại?"}
 C -->|Có| D["Chặn dòng trùng và báo người nhận"]
 C -->|Không| E{"Vượt dung sai?"}
 E -->|Có| F["Chờ duyệt và kiểm tra lại phiên bản"]
 E -->|Không| G["Tách lượng đạt và không đạt"]
 F -->|Được duyệt| G
 G --> H["Khóa số dư và ghi một lần theo mã yêu cầu"]
 H --> I["Trả lượng đã nhận cho Purchase"]
~~~

### Chuyển kho · WHS-MF-03

~~~mermaid
flowchart TD
 A["Đối chiếu vị trí, quyền nguồn và khả dụng"] --> B["Ghi giảm nguồn và tăng đang chuyển"]
 B --> C{"Kho đích đã kiểm nhận?"}
 C -->|Chưa| D["Giữ lượng đang chuyển"]
 D -->|Hủy sau khi gửi| E["Lập phiếu hoàn chuyển tham chiếu bản gốc"]
 C -->|Rồi| F["Tăng tồn đích và giảm đang chuyển theo lượng nhận"]
 F --> G{"Còn chênh lệch?"}
 G -->|Có| H["Mở đối soát, giữ phần chưa nhận"]
 G -->|Không| I["Đóng phiếu chuyển"]
~~~

### Truy vết và trả hàng · WHS-MF-05

~~~mermaid
flowchart TD
 A["Nhận mã lô, serial hoặc chứng từ"] --> B{"Xác minh được nguồn?"}
 B -->|Không| C["Cách ly và chờ xác minh"]
 B -->|Có| D["Nối lịch sử nhập, chuyển, xuất và số đã trả"]
 D --> E["Ghi lý do, kiểm chất lượng và hạn dùng"]
 E --> F{"Quyết định được duyệt"}
 F -->|Đạt| G["Ghi tái nhập theo dòng gốc"]
 F -->|Chưa đạt| C
 F -->|Loại bỏ| H["Lập chứng từ xử lý có lý do"]
~~~

## Điểm nối với hai thành viên

Toàn chuyển dòng đơn bán và lượng đã giữ cho sổ chung. Khánh trả mã biến động để Toàn liên kết phiếu xuất. Khi có hàng trả, Khánh dùng mã dòng xuất để kiểm tra lượng còn được trả. Thái Dương nhận mốc chốt và lịch sử biến động, gửi lượng điều chỉnh được duyệt. Cả ba dùng chung một dịch vụ ghi sổ dự kiến, khóa theo thứ tự ổn định và ghi số dư, biến động, audit trong một giao dịch.

## Hai bài toán AI cần đánh giá trước khi huấn luyện

| Yếu tố | WHS-AI-01 · Dự báo | WHS-AI-02 · Phát hiện bất thường |
|---|---|---|
| Dữ liệu và nhãn | Bán theo tuần, lịch hết hàng, khuyến mại đã biết, trả hàng tách riêng. Nhãn là nhu cầu tương lai, đánh dấu tuần bị giới hạn bởi hết hàng. | Biến động theo ngày và lý do. Nhãn từ kiểm kho xác minh, tách sự kiện tổng hợp và ẩn danh tính nhân viên. |
| Sàn dữ liệu | 20 chuỗi × 104 tuần hoặc hai mùa tương đương. Giữ ít nhất 12 mốc cuối. | 20 chuỗi × 180 mốc, 100 sự kiện xác minh, ít nhất 30 sự kiện trong test. |
| Mô hình và đối chứng | Dự báo phân vị chung cho chuỗi bán gián đoạn. So với mùa vụ, Croston/SBA và hồi quy trễ. | Mô hình chuỗi học tái tạo hoặc phân loại có giám sát. So với MAD trượt và Isolation Forest. |
| Ngưỡng đề xuất trong chuẩn | WAPE hoặc MASE giảm tương đối ít nhất 10% so với đối chứng mạnh nhất đã khóa và so với mùa vụ. Báo cáo pinball và độ phủ khoảng 80%, mục tiêu 70–90%. | Recall theo sự kiện ≥ 0,75, precision ≥ 0,60 cùng ngưỡng, tối đa 1 cảnh báo sai mỗi chuỗi trên 30 mốc. Cải thiện chỉ số chính ít nhất 5 điểm phần trăm so với đối chứng mạnh nhất. |
| Ca khó phối hợp | SKU mới đồng thời hết hàng dài ngày, tuần không bán khác tuần thiếu dữ liệu. | Mùa cao điểm trùng điều chỉnh hợp lệ sau đếm. Kiểm tra chuyển hai đầu và lỗi đồng bộ. |

Mỗi mô hình cần nguồn và quyền dùng, mã kiểm tra dữ liệu, ba lần kiểm định cuốn chiếu, tập cuối độc lập, học chuẩn hóa chỉ trên tập huấn luyện, hai thí nghiệm loại bỏ thành phần, khoảng tin cậy 95%, checkpoint, phân tích ít nhất 20 lỗi và 30 ca tích hợp. Chạy nội bộ, kiểm tra khi mất quyền, nguồn đổi hoặc mô hình ngừng. Chưa có dữ liệu đạt chuẩn để huấn luyện.

## Câu hỏi trình duyệt G0

1. Ai có quyền xác nhận từng kho và duyệt hàng vượt dung sai? Có cho phép âm tồn trong trường hợp nào?
2. SKU, đơn vị, hệ số quy đổi thuộc nguồn nào? Serial duy nhất theo SKU hay toàn đơn vị? Lưu truy vết trong bao lâu?
3. Giao dịch muộn sau khi chốt sổ được đối soát theo mốc nào? Khi nào phải đếm lại?
4. Ai cấp quyền dữ liệu và xác minh nhãn AI? Cấu hình máy, ngân sách, tiêu chí đo và người duyệt là gì?

Chưa có phê duyệt cho các điểm trên. Nhóm kiểm tra tính khả thi bằng mô hình độc lập trước khi triển khai trên ERP.Core.
