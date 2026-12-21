# Báo cáo tuần 1 của TV-2 — Toàn

**Đề tài:** Phân hệ Inventory trên ERP.Core  
**Phạm vi:** Phân tích xuất kho và khảo sát dữ liệu dự báo  
**Truy vết:** WHS-FR-02 → WHS-MF-02 → WHS-AC-02; WHS-FR-06 → WHS-MF-06 → WHS-AC-06

## Kết quả tuần 1

- Đã đọc code mẫu Inventory và ghi nhận giới hạn của mẫu.
- Đã phân tích đặt giữ/xuất, input/output, trạng thái, thiếu hàng và tranh chấp đồng thời.
- Đã vẽ quy trình đặt giữ/xuất để nhóm duyệt.
- Đã rà yêu cầu AI dự báo và khảo sát nguồn/quyền dữ liệu theo hồ sơ có trong repo.
- Chưa tìm thấy dataset lịch sử bán hàng dạng CSV/XLSX/JSONL/Parquet/SQL trong repo hiện tại. Đây không chứng minh nhóm/chủ nghiệp vụ không có dữ liệu ở nguồn khác.
- Chưa thể xác nhận G0/G1 hoặc huấn luyện vì chưa có dataset, chủ dữ liệu, quyền sử dụng và các policy đã được chốt.

## 1. Đọc và thực hành code mẫu

Đọc `Modules/Inventory/Examples/README.md` theo thứ tự route, workflow, controller/draft service, queued job và fixtures. `Workflow.php` whitelist input, cung cấp sample và kiểm tra snapshot khả dụng. `fixtures.json` chỉ là dữ liệu kiểm tra code.

Mẫu dùng vùng `training_*`, revision, ACL, idempotency, audit và queue để minh họa kỹ thuật. Nó **không** phải reservation thật, stock ledger, phiếu xuất thật, giải quyết tranh chấp tồn thật hay model AI. Kết quả `passed` chỉ là validator mẫu thông qua, không phải duyệt nghiệp vụ/nghiệm thu.

Fixture hợp lệ có `on_hand=10`, `reserved=5`, `requested=4`: khả dụng snapshot là 5, còn 1 sau lượng đề nghị giữ. Đây chỉ là phép tính validator, chưa ghi giữ vào tồn.

README hướng dẫn thử thêm fixture cần xem lại, revision conflict 409 khi hai tab sửa, retry idempotency key, sửa record sau khi queue, thu hồi quyền/tắt module trước lúc worker xử lý và truy cập record người khác. Các ca này kiểm tra khung mẫu; không được tính là test acceptance WHS-MF-02 thật hoặc dữ liệu AI.

## 2. Phân tích WHS-MF-02: đặt giữ và xuất hàng

### Tác nhân và dữ liệu

- **Tác nhân:** Thủ kho, Nhân viên bán hàng.
- **Kích hoạt:** Đơn cần giữ hoặc giao hàng.
- **Tiền điều kiện:** Có yêu cầu xuất hợp lệ và quyền thao tác phù hợp.
- **Input:** Chứng từ/yêu cầu nguồn, SKU, kho, số lượng, available/reserved, version snapshot, vị trí/lô khi áp dụng, actor và idempotency key.
- **Output:** Kết quả giữ/xuất, trạng thái, số lượng thực hiện, lượng giữ còn lại/được giải phóng, liên kết chứng từ và audit.

### Luồng chuẩn

1. Nhận yêu cầu xuất hợp lệ; server kiểm tra quyền và nguồn.
2. Đọc snapshot tồn có thẩm quyền và tính khả dụng theo quy ước chung.
3. Tạo/xác nhận lượng đặt giữ; đặt giữ riêng biệt với xuất.
4. Chọn vị trí/lô phù hợp theo policy nhóm đã chốt và chuẩn bị hàng.
5. Ghi lượng thực xuất, xác nhận version/chứng từ chưa đổi.
6. Trong transaction, ghi movement có nguồn và idempotency key, giảm tồn đúng lượng xác nhận, giải phóng lượng giữ tương ứng.
7. Ghi actor, thời điểm, trạng thái trước/sau, lý do và liên kết hồ sơ để truy vết.

### Sơ đồ quy trình

```mermaid
flowchart TD
    A[Nhận yêu cầu xuất hợp lệ] --> B{Server xác minh quyền và nguồn?}
    B -- Không --> X[Từ chối, ghi lý do]
    B -- Có --> C[Đọc snapshot tồn và version]
    C --> D[Tính lượng khả dụng theo policy đã chốt]
    D --> E{Có lượng khả dụng?}
    E -- Không --> F[Phản hồi thiếu hàng / lượng có thể đáp ứng]
    E -- Có --> G[Đặt giữ bằng transaction / atomic update]
    G --> H{Giữ thành công, không conflict?}
    H -- Không --> I[Trả conflict, yêu cầu tải snapshot mới]
    H -- Có --> J[Chọn vị trí/lô và chuẩn bị hàng]
    J --> K[Ghi lượng thực xuất, kiểm tra version]
    K --> L{Idempotency key đã xử lý?}
    L -- Có --> M[Trả kết quả cũ, không tạo hiệu ứng lần hai]
    L -- Không --> N[Transaction: ghi phiếu, giảm tồn, giải phóng giữ]
    N --> O[Lưu audit và liên kết chứng từ nguồn]
    O --> P[Hoàn tất]
```

### Nhánh lỗi và invariant

- Thiếu hàng: requirement nói trả phần có thể đáp ứng; partial reservation/backorder cụ thể phải chốt, không tự đặt policy.
- Tranh chấp đồng thời: dùng khóa/atomic update. RQ-CORE-02 yêu cầu hai đơn tranh 5 sản phẩm cuối thì tổng giữ tối đa 5.
- Retry: cùng key không tạo giữ/phiếu/movement lần hai; xuất trùng không trừ tồn thêm.
- Snapshot cũ: version check; báo conflict/tải lại, không âm thầm ghi đè.
- Khả dụng theo invariant chung = tồn thực tế trừ lượng đặt giữ và phần không được sử dụng; không cộng trùng hàng đang chuyển. Cần thống nhất service/snapshot với nhóm trưởng.
- Chỉ giao dịch đã xác nhận được đổi tồn; không sửa số dư trực tiếp.
- Kiểm quyền ở server, kể cả URL trực tiếp; audit actor/thời điểm/trạng thái/lý do. Quyền phải giới hạn theo kho/bản ghi theo quyết định nhóm.
- Tài liệu chung nêu phiếu kho `Nháp → Chờ xử lý → Hoàn tất`, hủy trước hoàn tất. State riêng cho reservation, hủy/expiry/giải phóng cần được nhóm xác nhận, không tự coi ví dụ là policy.

## 3. Khảo sát WHS-MF-06: AI dự báo nhu cầu

| Thành phần | Yêu cầu đã rà |
|---|---|
| Input | Xuất bán/tiêu thụ theo SKU–kho–tuần; lịch hết hàng; khuyến mại đã biết tại cutoff; hàng trả tách riêng. |
| Target | Nhu cầu tuần tương lai; phân biệt lượng bán quan sát với nhu cầu bị mất khi hết hàng. Không suy nhãn từ output model. |
| Model | Global forecaster cho intermittent demand và quantile; đánh giá riêng slow/fast mover; nộp train code, loss/objective, config, seed, checksum và checkpoint/adapter đã thay đổi. |
| Output | Horizon 4/8/12 tuần; p10/p50/p90; cờ censor; snapshot/cutoff, model/source/schema version; abstain nếu thiếu căn cứ. |
| Ca khó | SKU mới, tuần không bán, hết hàng kéo dài, trả hàng lớn, đổi UoM; có test kết hợp ít nhất hai điều kiện khó. |
| Dữ liệu/split | Sàn 20 chuỗi × 104 mốc tuần hoặc độ phủ tương đương hai mùa; ít nhất 12 mốc test cuối; ba rolling-origin folds; giữ test theo thời gian, không random split. |
| Baseline | Yêu cầu nêu seasonal-naive, Croston/SBA và linear lag; tối thiểu hai baseline công bằng cùng split/input/candidate pool. Chốt cụ thể trong protocol trước train. |
| Metric | WAPE hoặc MASE qua ba folds; pinball loss; coverage interval 80%. Chuẩn đặt ngưỡng khởi điểm giảm lỗi gộp tương đối ≥10% so seasonal-naive; đây là điều kiện cần khóa tại G0, chưa phải kết quả đã đạt. |
| Tích hợp | Job nền có idempotency/retry/timeout/failure state; worker kiểm quyền/nguồn lại; đề nghị chỉ hỗ trợ đặt giữ/bổ sung, không tự tạo đơn mua/sửa tồn; người dùng quyết định. |
| Bằng chứng nghiệm thu | Manifest, split hashes, train code, checkpoint checksum, report, baseline và ablation; tối thiểu 30 ca tích hợp và phân tích ít nhất 20 lỗi model; chạy lại được từ checkout sạch. |

### Khảo sát nguồn/quyền dữ liệu

- `Examples/fixtures.json` và `Examples/ai_contract.json` là fixture/hợp đồng, không phải dataset forecast đủ huấn luyện/nghiệm thu.
- Rà repo hiện tại không thấy tệp CSV/XLSX/JSONL/Parquet/SQL chứa lịch sử bán/tiêu thụ. Cần hỏi nhóm trưởng/chủ nghiệp vụ về DB/file/nguồn có quyền nằm ngoài repo.
- `REFERENCE_SOURCES.md` đăng ký `D365-DEMAND`. Microsoft Learn mô tả Auto-ARIMA, ETS, Prophet, XGBoost, best-fit và custom algorithms. Đây là nguồn tham khảo hành vi/sản phẩm, không cấp dataset cho nhóm, không chứng minh thuật toán nội bộ của vendor, và không thay yêu cầu tự huấn luyện.
- Chưa có dataset cụ thể nên chưa thể xác minh owner/license/consent, PII, khoảng thời gian, schema, checksum, nhãn hay đủ 20 chuỗi × 104 tuần. Nếu không có dữ liệu thật/benchmark hợp pháp và phù hợp, ghi “chưa đủ điều kiện huấn luyện”; dữ liệu tổng hợp chỉ bổ sung train/stress/fixture, không làm toàn bộ test.

### Manifest cần lập khi chủ dữ liệu cung cấp nguồn

```text
dataset_id:
owner_or_source_url:
license_or_consent_and_scope:
collection_time_and_time_range:
sample_unit: SKU × warehouse × week
schema_and_field_definitions:
timezone_and_week_boundary:
source_version_and_checksum:
raw_count / cleaned_count / excluded_count:
SKU_count / warehouse_count / weeks_per_series:
missingness_and_zero-vs-stockout-definition:
returns_and_promotion_handling:
label/target_definition_and_horizon:
access_scope_and_storage_location:
train/validation/test cutoff and split hashes:
known limitations / approval owner:
```

## 4. Việc cần xác nhận ở G0

1. Ai sở hữu dữ liệu bán/tiêu thụ; TV-2 được dùng, gán nhãn, train và demo trong phạm vi nào?
2. Dataset ở đâu, schema/tuần/timezone nào; có ít nhất 20 chuỗi với 104 mốc (hoặc tương đương hai mùa) không?
3. Nguồn stockout/availability nào phân biệt zero demand và lost demand; ai review target khi bị censor?
4. Cách xử lý trả hàng, promotion, đổi UoM, SKU/kho mới; cutoff nào bảo đảm feature chỉ chứa thông tin đã biết lúc dự báo?
5. Chọn metric chính WAPE hay MASE, baseline cụ thể, interval/coverage, ngưỡng và ngân sách phần cứng/thời gian.
6. Policy đặt giữ/xuất: phạm vi quyền, partial fulfillment/backorder, tồn âm, chọn lô/vị trí, hủy/giải phóng giữ và retention/audit.
7. Service tồn, transaction/lock, version/idempotency contract, API và queue/runtime thống nhất với nhóm trưởng.

## 5. Trạng thái công việc tuần 1

- [x] Đọc README mẫu và Workflow/fixtures/AI contract Inventory.
- [x] Phân tích FR-02/MF-02/AC-02, RQ-CORE-02; ghi input/output, luồng, trạng thái và ngoại lệ.
- [x] Vẽ sơ đồ đặt giữ/xuất.
- [x] Rà FR-06/MF-06/AC-06, AI-01-RQ-01..10 và chuẩn AI liên quan.
- [x] Khảo sát nguồn tham khảo và kiểm tra dataset có trong repo.
- [ ] Nhóm trưởng/chủ nghiệp vụ duyệt sơ đồ, policy và contract tại G0.
- [ ] Chủ dữ liệu cung cấp quyền, schema và lịch sử; hoàn thành manifest và xác nhận tính khả thi G1.
- [ ] Chỉ sau G0/G1 mới khóa experiment protocol và đi tiếp baseline/train.

## Nguồn

- ERP.Core: `Modules/Inventory/REQUIREMENTS.md` (mục 3–6, 8–13), `Modules/Inventory/Examples/README.md`, `Examples/Workflow.php`, `Examples/fixtures.json`, `Examples/ai_contract.json`.
- ERP.Core: `AI_REQUIREMENTS_STANDARD.md` (DATA-01..04, EXP-01..04, Forecast), `REFERENCE_SOURCES.md`, `CUSTOMIZATION_GUIDE.md`, `STUDENT_EXAMPLES.md`.
- Microsoft Learn, [Demand forecasting algorithms](https://learn.microsoft.com/en-us/dynamics365/supply-chain/demand-planning/forecast-algorithm-types).
