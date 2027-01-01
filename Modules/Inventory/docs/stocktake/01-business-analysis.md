# TUẦN 1 – PHÂN TÍCH NGHIỆP VỤ KIỂM KÊ KHO (TV3)

**Dự án:** ERP.Core / `Modules/Inventory`  
**Thành viên:** Thái Dương – TV3  
**Phạm vi:** Kiểm kê và duyệt điều chỉnh tồn  
**Truy vết:** `WHS-FR-04` → `WHS-MF-04` → `WHS-AC-04`; `WHS-RQ-CORE-04`  
**Nguồn yêu cầu:** `Modules/Inventory/REQUIREMENTS.md` v2.0 (15/12/2026), `CUSTOMIZATION_GUIDE.md` v1.0 (14/12/2026)  
**Trạng thái:** Tài liệu phân tích tuần 1; chưa phải chức năng đã triển khai.

## 1. Mục tiêu

Kiểm kê nhằm đối chiếu số lượng tồn trên sổ với số lượng kiểm đếm thực tế, phát hiện chênh lệch, tổ chức đếm lại và phê duyệt điều chỉnh có truy vết. Hệ thống phải bảo đảm tồn sau kiểm kê đối chiếu được với **chênh lệch đã duyệt**, không sửa trực tiếp số dư để thay cho chứng từ điều chỉnh (`WHS-AC-04`).

## 2. Phạm vi và quan hệ với các phần khác

- **TV3 thực hiện:** phân tích đợt kiểm kê, snapshot số sổ, số đếm, đối soát giao dịch phát sinh, đếm lại, phê duyệt, điều chỉnh tồn và lịch sử.
- **Dùng dữ liệu chung:** kho, vị trí, SKU, đơn vị tính (UoM), lô/serial, tồn và chứng từ nhập/xuất/chuyển. Không xây bảng số dư độc lập với phần Inventory cốt lõi.
- **Liên kết AI:** kết quả `WHS-MF-07` chỉ đề nghị đối soát, không tự duyệt hoặc tự điều chỉnh tồn.
- **Ngoài phạm vi tuần 1:** lập trình Laravel, migration, giao diện chạy thật, model AI.

## 3. Tác nhân và phân quyền

| Tác nhân | Trách nhiệm | Giới hạn |
|---|---|---|
| Thủ kho | Lập đợt theo kho được phép, chốt phạm vi, ghi số đếm và đếm lại, gửi duyệt | Không mặc nhiên được duyệt |
| Quản lý kho | Xem đối soát, duyệt/từ chối lượng điều chỉnh, ghi lý do | Chỉ trong phạm vi được cấp quyền |
| Inventory | Lưu snapshot, tính chênh lệch, kiểm tra version, tạo giao dịch điều chỉnh và audit | Không tự bỏ qua phê duyệt |
| AI bất thường | Đưa danh sách giao dịch/đợt cần kiểm tra | Không kết luận gian lận |

Mọi thao tác phải kiểm tra quyền **trên server và theo bản ghi**, kể cả truy cập URL trực tiếp, tải file, xuất báo cáo và tác vụ nền. Quyền chi tiết cần chốt ở G0.

## 4. Luồng nghiệp vụ `WHS-MF-04`

**Kích hoạt:** Bắt đầu một đợt kiểm kê.  
**Tiền điều kiện:** Đã xác định phạm vi và thời điểm kiểm kê; người thao tác có quyền.  
**Hậu điều kiện:** Có kết quả đếm, quyết định duyệt, giao dịch điều chỉnh nếu được chấp thuận và lịch sử đối chiếu.

1. **Lập đợt:** Chọn kho, SKU hoặc vị trí; ghi mốc chốt, người lập và mã đợt.
2. **Chụp số sổ:** Lưu `count_snapshot` tại cutoff, phiên bản nguồn và quy tắc xử lý giao dịch đang chạy.
3. **Kiểm đếm:** Nhập `counted_quantity` theo đúng đơn vị/vị trí/lô; ghi người đếm, thời điểm và số lần đếm.
4. **Đối soát:** Tổng hợp nhập/xuất/chuyển/điều chỉnh phát sinh từ snapshot theo cutoff để so sánh cùng mốc.
5. **Đếm lại:** Với chênh lệch lớn theo tolerance đã được duyệt, yêu cầu đếm lại và lưu cả kết quả cũ/mới.
6. **Xét duyệt:** Quản lý xem số sổ, số đếm, movements, lý do và lượng đề nghị điều chỉnh; duyệt hoặc từ chối.
7. **Điều chỉnh:** Tạo giao dịch có tham chiếu đợt, lý do, người duyệt, mã chống trùng; cập nhật tồn bằng cơ chế giao dịch chung.
8. **Lưu vết:** Lưu người thao tác, thời điểm, trạng thái trước/sau, version, chứng từ và lý do.

**Vòng đời từ yêu cầu:** Lập đợt → Đếm → Duyệt → Điều chỉnh. Trạng thái chi tiết như `draft`, `counting`, `pending_approval`, `approved`, `rejected`, `adjusted` chỉ là **đề xuất thiết kế**, chưa được G0 phê duyệt.

## 5. Công thức và xử lý cutoff

Ký hiệu:
- `Q0`: tồn hệ thống tại thời điểm chụp số sổ `T0`.
- `M`: tổng biến động hợp lệ tác động đến phạm vi đếm từ `T0` đến thời điểm đếm, có dấu tăng/giảm đúng.
- `Qr = Q0 + M`: số sổ quy chiếu về thời điểm đếm.
- `Qc`: số đếm thực tế.
- `Δ = Qc - Qr`: chênh lệch cần đối soát.

| Δ | Ý nghĩa |
|---|---|
| = 0 | Khớp |
| > 0 | Thừa |
| < 0 | Thiếu |

**Ví dụ minh họa:** Snapshot 100; sau snapshot xuất hợp lệ 10; khi đếm còn 88. Số sổ quy chiếu = 90, chênh lệch = −2, **không phải −12**. Ví dụ chỉ đúng khi các movement được ghi đầy đủ và quy chiếu cùng thời điểm. Chính sách cutoff, xử lý giao dịch đồng thời và thời điểm hiệu lực phải được nhóm chốt tại G0.

## 6. Dữ liệu nghiệp vụ cần lưu (đối tượng logic)

| Đối tượng | Thông tin tối thiểu đề xuất |
|---|---|
| Đợt kiểm kê | Mã đợt, kho/phạm vi, cutoff, trạng thái, người tạo, version |
| Snapshot | Đợt, SKU, vị trí/lô, số sổ, đơn vị, thời điểm, source version |
| Dòng đếm | Đợt, SKU, số đếm, lần đếm, người đếm, thời điểm |
| Giao dịch đối soát | Mã chứng từ, loại movement, số lượng, mốc hiệu lực, version |
| Quyết định duyệt | Người duyệt, lượng duyệt, lý do, thời điểm, trạng thái |
| Giao dịch điều chỉnh | Mã chống trùng, đợt nguồn, lượng điều chỉnh, lý do, audit |

Đây **không phải** tên bảng/migration cuối cùng. Tuần 2 đối chiếu cấu trúc tồn chung của Khánh trước khi chốt ERD.

## 7. Quy tắc nghiệp vụ và ngoại lệ

| Tình huống | Xử lý bắt buộc/đề xuất |
|---|---|
| Nhập/xuất trong lúc kiểm kê | Đối soát theo cutoff trước khi duyệt (`WHS-RQ-CORE-04`) |
| Chênh lệch lớn | Đếm lại; ngưỡng tolerance phải chốt G0 |
| Không có quyền duyệt | Server từ chối, không thay đổi tồn |
| Hai người duyệt đồng thời | Kiểm tra version/khóa; chỉ một quyết định có hiệu lực |
| Gửi lại giao dịch điều chỉnh | Idempotency; không tăng/giảm tồn lần hai |
| Điều chỉnh bị lỗi giữa chừng | Transaction/khôi phục nhất quán; không ghi hoàn thành sai |
| Từ chối/hủy | Lưu lý do và tham chiếu hồ sơ gốc |
| Sai UoM/lô/serial | Yêu cầu xác minh, không tự quy đổi hay bỏ qua |
| Tồn âm/hàng cách ly | Áp dụng policy đã duyệt, không tự cho phép |
| Module tắt/quyền bị thu hồi | Chặn truy cập mới; giữ trạng thái truy vết job đang chạy |

**Bất biến:** Mỗi biến động tồn có chứng từ nguồn, mã chống trùng và audit. Không sửa số dư trực tiếp. Tồn khả dụng phải trừ phần giữ/không được sử dụng; không cộng trùng hàng đang chuyển.

## 8. Yêu cầu phi chức năng

- Kiểm tra ACL theo module, kho và bản ghi; bảo vệ cả URL trực tiếp và export.
- Dùng transaction, version check, idempotency cho hành động nhạy cảm.
- Lưu lịch sử người thực hiện, thời điểm, lý do, trạng thái trước/sau.
- Thiết kế migration tương thích và có kế hoạch nâng cấp/phục hồi; không sửa migration đã chạy chung.
- Tác vụ dài phải có queue, timeout, trạng thái và xử lý lỗi.
- Hiển thị rõ đơn vị tính, múi giờ, cutoff, trạng thái và hướng xử lý lỗi.

## 9. Kịch bản nghiệm thu dự kiến `WHS-AC-04`

| Mã test đề xuất | Tình huống | Kết quả mong đợi |
|---|---|---|
| `TV3-TC-01` | Snapshot 100, đếm 98, không movement | Δ = −2; chưa duyệt thì không đổi tồn |
| `TV3-TC-02` | Snapshot 100, xuất 10, đếm 88 | Quy chiếu 90, Δ = −2 |
| `TV3-TC-03` | Gửi cùng adjustment hai lần | Chỉ một giao dịch có hiệu lực |
| `TV3-TC-04` | Người không quyền duyệt qua URL/API | Bị từ chối ở server |
| `TV3-TC-05` | Hai người duyệt cùng version | Một thành công, một conflict/đã xử lý |
| `TV3-TC-06` | Chênh lệch vượt tolerance | Yêu cầu đếm lại theo policy đã chốt |
| `TV3-TC-07` | Cố sửa số sổ trực tiếp | Bị chặn; phải tạo giao dịch điều chỉnh |
| `TV3-TC-08` | Lỗi giữa các bước điều chỉnh | Không tạo trạng thái hoàn thành sai |

Các ca trên là **thiết kế kiểm thử**, chưa phải bằng chứng đã chạy.

## 10. Truy vết nguồn và quyết định G0

| Chủ đề | Căn cứ | Trạng thái |
|---|---|---|
| Quy trình kiểm kê/điều chỉnh | `WHS-FR-04`, `WHS-MF-04`, `WHS-RQ-CORE-04` | Yêu cầu đã nêu |
| Không sửa trực tiếp số sổ | `WHS-AC-04` | Bắt buộc |
| Hành vi tham khảo kiểm kê | Odoo 18, *Inventory adjustments* (theo registry yêu cầu) | Chỉ tham khảo, không suy chính sách ERP.Core |
| Cutoff, tolerance, quyền duyệt, tồn âm, UoM, lô/serial, retention | Điểm G0 trong yêu cầu Inventory | **Chưa chốt** |
| Tên bảng, API, trạng thái chi tiết | Phối hợp Khánh/Toàn/Leader | **Đề xuất, chưa chốt** |

Trước khi code cần khai báo thay đổi trong `Modules/Inventory/CUSTOMIZATION.md` theo `CUSTOMIZATION_GUIDE.md`, có mã FR/MF/AC, nguồn, dữ liệu, quyền, migration, job và kiểm tra. Theo quy định dự án, thành viên làm trên fork và Leader tích hợp repo gốc.

## 11. Kết quả bàn giao tuần 1

Đã lập tài liệu phân tích cho `WHS-MF-04`: mục tiêu, tác nhân, luồng chính, cutoff, dữ liệu logic, ngoại lệ, phân quyền và kịch bản nghiệm thu `WHS-AC-04`. **Chưa tuyên bố đã lập trình hoặc nghiệm thu.** Kết quả là đầu vào cho thiết kế database và giao diện ở tuần 2.

