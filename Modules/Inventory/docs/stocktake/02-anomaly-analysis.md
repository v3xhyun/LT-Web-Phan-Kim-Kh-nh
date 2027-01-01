# TUẦN 1 – KHẢO SÁT DỮ LIỆU BẤT THƯỜNG INVENTORY (TV3)

**Dự án:** ERP.Core / `Modules/Inventory`  
**Thành viên:** Thái Dương – TV3  
**Phạm vi:** AI phát hiện bất thường luân chuyển và điều chỉnh tồn  
**Truy vết:** `WHS-FR-07` → `WHS-MF-07` → `WHS-AC-07`; `WHS-AI-02-RQ-01..10`  
**Căn cứ:** `Modules/Inventory/REQUIREMENTS.md` v2.0 (mục 13.2); `AI_REQUIREMENTS_STANDARD.md` v2.0 (15/12/2026); `CUSTOMIZATION_GUIDE.md`  
**Trạng thái:** Khảo sát tuần 1; chưa có dữ liệu thực được xác minh, model, checkpoint hoặc kết quả đo.

## 1. Mục tiêu và ranh giới

Phát hiện **sự kiện/đoạn thời gian bất thường trong chuỗi nhập, xuất và điều chỉnh tồn theo SKU–kho–ngày**, ưu tiên các trường hợp cần kiểm kho đối soát. Đây không chỉ là so sánh hai con số trong một phiếu kiểm kê.

**Ranh giới bắt buộc (`WHS-AI-02-RQ-08`):** AI chỉ tạo danh sách **đề nghị đối soát** liên kết `WHS-MF-04`, không tự điều chỉnh tồn, không tự duyệt và không kết luận gian lận. Người có quyền quyết định, ghi lý do chấp nhận/từ chối.

## 2. Truy vết 10 yêu cầu AI

| Mã | Nội dung | Đầu ra chuẩn bị |
|---|---|---|
| `WHS-AI-02-RQ-01` | Chuỗi nhập/xuất/điều chỉnh, nhãn sự kiện kiểm kho xác minh | Data dictionary, nguồn, nhãn, cutoff |
| `WHS-AI-02-RQ-02` | Tự huấn luyện temporal reconstruction/density hoặc supervised anomaly | Định hướng train, loss, checkpoint |
| `WHS-AI-02-RQ-03` | Sàn dữ liệu và split theo thời gian/nhóm chuỗi | Kế hoạch khả thi dữ liệu |
| `WHS-AI-02-RQ-04` | Score, đoạn thời gian, chỉ tiêu lệch, nguồn, độ chắc chắn | Output contract |
| `WHS-AI-02-RQ-05` | Ca khó nghiệp vụ, cả ca kết hợp | Danh sách tình huống |
| `WHS-AI-02-RQ-06` | Hai baseline và ít nhất hai ablation | Kế hoạch thực nghiệm |
| `WHS-AI-02-RQ-07` | Metric Anomaly, CI/slices, ngưỡng G0 | Kế hoạch đánh giá |
| `WHS-AI-02-RQ-08` | Tích hợp kiểm kê chỉ để đối soát | Ranh giới nghiệp vụ |
| `WHS-AI-02-RQ-09` | Chạy nội bộ, queue, version, idempotency | Kế hoạch vận hành |
| `WHS-AI-02-RQ-10` | Bằng chứng test, lỗi model, tái lập và G0..G4 | Checklist nghiệm thu sau này |

## 3. Đơn vị quan sát, dữ liệu đầu vào và nhãn (`DATA-01`, `DATA-02`)

**Đơn vị chuỗi:** một SKU tại một kho theo từng ngày.  
**Đơn vị sự kiện:** giao dịch nguồn hoặc đoạn bất thường có thời điểm, mã hồ sơ và phiên bản.  
**Ground truth:** sự kiện/đoạn bất thường **do kiểm kho xác minh**; output model chưa review không phải nhãn thật.

| Trường đề xuất | Ý nghĩa | Lưu ý |
|---|---|---|
| `sku_id`, `warehouse_id`, `date` | Khóa chuỗi | Truy vết nguồn |
| `movement_id`, `source_document_id` | Giao dịch/chứng từ | Chống trùng |
| `movement_type` | Nhập, xuất, điều chỉnh, chuyển | Phân biệt chuyển hai đầu |
| `quantity`, `uom` | Lượng và đơn vị | Quy đổi theo policy |
| `recorded_at`, `effective_at` | Mốc ghi nhận/hiệu lực | Cutoff và leakage |
| `reason_code` | Lý do điều chỉnh | Không tự điền lý do thiếu |
| `source_version`, `snapshot_hash` | Phiên bản/snapshot | Tái lập |
| `verified_label`, `verified_event_id` | Nhãn đã xác minh | Positive/negative/unknown cần hướng dẫn gán |
| `synthetic_flag` | Phân biệt dữ liệu tổng hợp | Không tính là sự kiện xác minh thực |

**Manifest cần có ở tuần 2:** nguồn/chủ sở hữu, giấy phép/consent, thời điểm thu thập, khoảng thời gian, schema/version, checksum, số bản ghi trước/sau làm sạch, phân bố nhãn, phần loại bỏ và quyền truy cập (`DATA-01`). Không commit PII hay dữ liệu khách hàng.

**Hướng dẫn nhãn dự kiến:**
- `positive`: sự kiện/đoạn bất thường đã được người có thẩm quyền xác minh.
- `negative`: đã xem xét và xác nhận không bất thường theo quy trình thống nhất.
- `unknown`: thiếu căn cứ hoặc chưa được kiểm tra; **không tự coi là negative**.
- `synthetic`: tình huống giả lập, đánh dấu riêng, không thay ground truth.

Hướng dẫn nhãn, người xác minh và cách giải quyết bất đồng phải được chốt G0/G1; không dùng danh tính nhân viên làm nhãn gian lận.

## 4. Feature khảo sát và nguyên tắc cutoff

- Tổng nhập, xuất, điều chỉnh theo SKU–kho–ngày; số giao dịch và tần suất điều chỉnh.
- Độ lớn thay đổi so với lịch sử, cửa sổ rolling, số ngày thiếu dữ liệu.
- Dấu hiệu mùa cao điểm, chuyển kho hai đầu, hàng đang chuyển và giao dịch đối soát sau kiểm kê.
- Lý do điều chỉnh, đơn vị tính, snapshot và trạng thái chứng từ nếu có quyền.

**Chống leakage (`DATA-03`):** chia dữ liệu trước chuẩn hóa/augmentation; không random shuffle dữ liệu thời gian; dùng ít nhất **ba rolling-origin folds** và tập test cuối chưa mở; giữ nhóm chuỗi/sự kiện liên quan không rò giữa train và test; feature phải có mốc `as-of`. Chỉ chọn ngưỡng trên validation, không dùng test để tune.

## 5. Các tình huống khảo sát bắt buộc (`RQ-05`)

| Mã | Tình huống | Đánh giá cần làm |
|---|---|---|
| `AN-01` | Điều chỉnh lớn nhưng hợp lệ sau kiểm kê | Xem phiếu duyệt và lý do, tránh báo sai |
| `AN-02` | Nhập/xuất tăng trong mùa cao điểm | So với lịch sử theo mùa |
| `AN-03` | Chuyển kho nguồn–đích, có in-transit | Tránh tính hai lần hoặc xem nhầm là mất hàng |
| `AN-04` | Thiếu ngày, thiếu chứng từ hoặc lý do | Báo chất lượng dữ liệu, có thể abstain |
| `AN-05` | Số âm do lỗi đồng bộ | Tách lỗi dữ liệu khỏi sự kiện nghiệp vụ |
| `AN-06` | Điều chỉnh lặp lại theo SKU–kho | Đề nghị đối soát nếu có lịch sử xác thực |
| `AN-07` | Cao điểm + chuyển kho hai đầu | Ca khó kết hợp, không bỏ kiểm tra |
| `AN-08` | Thiếu dữ liệu + điều chỉnh lớn | Không khẳng định bất thường khi thiếu căn cứ |

Các trường hợp này là **giả thuyết khảo sát**, không phải dữ liệu thực hay kết quả AI. Cảnh báo không chứng minh gian lận.

## 6. Dữ liệu minh họa, không dùng nghiệm thu

```csv
sku_id,warehouse_id,date,movement_type,quantity,reason_code,synthetic_flag
SKU01,WH01,2026-01-01,receipt,100,RECEIPT,true
SKU01,WH01,2026-01-02,outbound,20,SALE,true
SKU01,WH01,2026-01-03,adjustment,-2,STOCKTAKE_APPROVED,true
SKU02,WH01,2026-01-04,transfer_out,10,TRANSFER_01,true
SKU02,WH02,2026-01-05,transfer_in,10,TRANSFER_01,true
```

Tất cả dòng trên là **dữ liệu giả định** để minh họa schema; không phải dữ liệu đã được xác minh, không đủ huấn luyện và không được tính vào sàn nghiệm thu. Tuần 2 cần xác định nguồn dữ liệu thật/benchmark hợp pháp. Nếu không đủ dữ liệu, báo **chưa đủ điều kiện huấn luyện** và xử lý tại G0.

## 7. Quy mô dữ liệu và chia tập (`DATA-03`, `DATA-04`)

| Điều kiện đề bài | Mức yêu cầu | Hiện trạng tuần 1 |
|---|---|---|
| Chuỗi thời gian | ≥20 chuỗi, mỗi chuỗi ≥180 mốc | Chưa xác minh có dữ liệu |
| Sự kiện bất thường đã xác minh | ≥100 | Chưa thu thập/xác minh |
| Sự kiện test | ≥30 | Chưa lập test độc lập |
| Split | Theo thời gian và nhóm chuỗi; ≥3 rolling-origin folds | Mới lập nguyên tắc |
| Synthetic | Báo riêng, không thay dữ liệu thật | Chỉ có ví dụ minh họa |

Không tạo dữ liệu ngẫu nhiên để giả đạt sàn. Ngoại lệ về dữ liệu/ngưỡng phải được Leader/chủ nhiệm duyệt **trước khi train**.

## 8. Model, baseline và ablation (`EXP-01..04`)

**Model đề xuất nghiên cứu:** temporal reconstruction/density hoặc supervised anomaly, tự train/fine-tune tham số. Cần nộp code tiền xử lý, train/infer/evaluate, loss/objective, seed, config, checkpoint/adapter thay đổi và checksum. Chưa chọn kiến trúc cuối cùng khi chưa đánh giá dữ liệu.

**Hai baseline bắt buộc:**
1. Rolling z-score hoặc MAD theo SKU–kho.
2. Isolation Forest cơ sở.

**Hai ablation đề xuất:** bỏ feature lịch sử điều chỉnh; bỏ feature bối cảnh mùa vụ/chuyển kho. Cần chốt trước train và dùng cùng split, dữ liệu, ngân sách tuning.

**`experiment_protocol.md` cần chuẩn bị ở tuần 2 (`EXP-01`):** câu hỏi nghiệp vụ, target, cutoff, hash dữ liệu/split, metric, baseline, model, tuning, phần cứng/thời gian, ba seed khi có ngẫu nhiên, ngưỡng triển khai và người review.

**Báo cáo sau huấn luyện (`EXP-04`):** overall/slices, event matching, CI 95% theo đơn vị độc lập hoặc block/time series, ba seed khi có ngẫu nhiên, calibration/coverage nếu phù hợp, ≥20 lỗi model với ID, dự đoán, ground truth, giả thuyết nguyên nhân và hướng xử lý. Không tuyên bố vượt baseline khi CI chưa đủ rõ.

## 9. Ngưỡng nghiệm thu AI (`WHS-AC-07`)

| Chỉ số | Ngưỡng ban đầu của đề bài |
|---|---|
| Event recall | **≥0,75** |
| Event precision | **≥0,60** tại cùng ngưỡng |
| False alerts | **≤1 cảnh báo/chuỗi/30 mốc** |
| Đánh giá | Tách riêng chế độ mùa vụ, chốt event matching trước evaluate |
| So baseline mạnh nhất | Metric 0–1 chính cải thiện **ít nhất 5 điểm phần trăm** theo chuẩn chung, trừ khi G0 duyệt tiêu chí thay thế |
| Kiểm thử tích hợp | ≥30 ca cho chức năng AI |
| Phân tích lỗi | ≥20 lỗi model |

Đây là **mục tiêu chưa đo**, không phải thành tích model. G0 phải duyệt tính khả thi, dữ liệu, phần cứng và protocol; không được tự hạ ngưỡng sau khi xem test.

## 10. Luồng AI `WHS-MF-07` và tích hợp (`SYS-01..05`)

1. Người có quyền chọn phạm vi, server kiểm tra ACL và snapshot nguồn SKU–kho–ngày.
2. Kiểm tra schema, nhãn, cutoff; thiếu căn cứ thì trả reason/`abstained`.
3. Tạo request có idempotency key, input hash, source/model/schema version; đưa vào queue.
4. Worker kiểm tra lại quyền và chạy checkpoint nhóm tự huấn luyện.
5. Trả anomaly score, khoảng thời gian, chỉ tiêu lệch, nguồn, mức chắc chắn hoặc trạng thái thất bại.
6. UI hiển thị dữ liệu gốc và đề nghị; người có quyền chấp nhận/từ chối kèm lý do.
7. Chấp nhận chỉ **mở danh sách cần đối soát trong `WHS-MF-04`**, không tự sửa tồn.
8. Lưu audit, model version, quyết định; nguồn/quyền đổi thì đề nghị cũ `expired`.

**Vòng đời dự đoán (`SYS-01`):** `requested → queued → running → proposed / abstained / failed → accepted / rejected / expired`.

**Kiểm tra sau này:** IDOR, sai quyền kho, source version thay, hai người chấp nhận cùng lúc, retry trùng, model down/timeout/OOM, worker restart, 1 và 5 job đồng thời, người dùng từ chối, nguồn bị thu hồi. Có ≥30 ca tích hợp, bao gồm các ca khó kết hợp. AI lỗi không được làm hỏng luồng kiểm kê gốc.

## 11. Chạy nội bộ, không API bên thứ ba (`LOCAL-01..03`)

- Train, inference, embedding, đánh giá và các bước model khác phải chạy bằng dịch vụ do nhóm vận hành nội bộ; không gọi hosted API, cloud fallback hoặc telemetry gửi dữ liệu.
- Chỉ cho endpoint/service/port nội bộ trong allowlist; chặn redirect ra ngoài và runtime egress Internet (DNS/IPv4/IPv6/proxy).
- Model/artifact có license, checksum và registry; không tự tải model khi runtime.
- Nghiệm thu sau này cần chạy với Internet bị chặn, thử endpoint vendor/redirect, timeout/retry và nộp cấu hình mạng cùng deny logs. Unit test giả HTTP **không đủ** chứng minh tuân thủ.

Đây là yêu cầu thiết kế và kiểm thử ở giai đoạn sau, **không phải bằng chứng hiện đã đạt**.

## 12. G0–G4, phụ thuộc và bàn giao tuần 1

| Cổng | Nội dung cần có | Trạng thái TV3 hiện tại |
|---|---|---|
| **G0** | Chốt bài toán WHS, nguồn, policy, khả thi dữ liệu, protocol, ngưỡng/hardware | Tài liệu phân tích đã chuẩn bị; **chưa được duyệt** |
| **G1** | Dataset, manifest, nhãn, split IDs, leakage audit | Tuần 2 và sau đó |
| **G2** | Train code, checkpoint, baseline, ablation, metric, CI/lỗi | Tuần 3–4 và sau đó |
| **G3** | API/UI/queue, 30 ca, ACL/idempotency/model down | Tuần 5 và sau đó |
| **G4** | Demo end-to-end, tái lập, rollback, local-only evidence | Tuần 6 và nghiệm thu |

**Cần phối hợp:** Khánh cung cấp schema tồn/movement và quyền nguồn; Toàn cung cấp hợp đồng xuất/chuyển; Leader/chủ nghiệp vụ chốt cutoff, tolerance, nguồn dữ liệu, nhãn, ngưỡng, phần cứng và các ngoại lệ G0.

**Nguồn tham khảo:** `Modules/Inventory/REQUIREMENTS.md` mục 13.2; `AI_REQUIREMENTS_STANDARD.md` mục 2–8; `CUSTOMIZATION_GUIDE.md`; `REFERENCE_SOURCES.md`; Microsoft Power BI *Anomaly detection tutorial* được registry nêu làm tham khảo hành vi, **không phải bằng chứng vendor dùng model của nhóm**.

**Kết luận:** Tuần 1 đã xác định bài toán, dữ liệu/nhãn cần khảo sát, ca khó, tiêu chuẩn AI và kế hoạch đánh giá. Chưa có bằng chứng model được huấn luyện hay dữ liệu đạt sàn. Kết quả là đầu vào để thiết kế dataset/manifest và giao diện ở tuần 2.
