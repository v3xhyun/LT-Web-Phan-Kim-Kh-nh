-- Mô hình thử nghiệm SQLite, dùng trên cơ sở dữ liệu trống, tách khỏi ERP.Core.
PRAGMA foreign_keys=ON;
BEGIN;

-- Nhóm sản phẩm
CREATE TABLE inv_categories (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    parent_id INTEGER,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,parent_id) REFERENCES inv_categories(scope,id),
    UNIQUE(scope,code),
    CHECK(parent_id <> id)
) STRICT;

-- Sản phẩm
CREATE TABLE inv_products (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    category_id INTEGER NOT NULL,
    sku TEXT NOT NULL,
    name TEXT NOT NULL,
    base_uom TEXT NOT NULL,
    tracking TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,category_id) REFERENCES inv_categories(scope,id),
    UNIQUE(scope,sku)
) STRICT;

-- Kho
CREATE TABLE inv_warehouses (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    timezone TEXT NOT NULL,
    UNIQUE(scope,id),
    UNIQUE(scope,code)
) STRICT;

-- Vị trí
CREATE TABLE inv_warehouse_locations (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    warehouse_id INTEGER NOT NULL,
    code TEXT NOT NULL,
    usage TEXT NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,warehouse_id,code)
) STRICT;

-- Lô hàng
CREATE TABLE inv_product_batches (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    product_id INTEGER NOT NULL,
    lot_code TEXT NOT NULL,
    expires_on TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,product_id) REFERENCES inv_products(scope,id),
    UNIQUE(scope,product_id,lot_code)
) STRICT;

-- Số sê-ri
CREATE TABLE inv_product_serials (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    product_id INTEGER NOT NULL,
    batch_id INTEGER,
    serial_code TEXT NOT NULL,
    status TEXT NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,product_id) REFERENCES inv_products(scope,id),
    FOREIGN KEY(scope,batch_id) REFERENCES inv_product_batches(scope,id),
    UNIQUE(scope,product_id,serial_code)
) STRICT;

-- Số dư theo vị trí
CREATE TABLE inv_inventories (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    location_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    batch_id INTEGER,
    serial_id INTEGER,
    tracking_key TEXT NOT NULL,
    on_hand INTEGER NOT NULL,
    reserved INTEGER NOT NULL,
    blocked INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,location_id) REFERENCES inv_warehouse_locations(scope,id),
    FOREIGN KEY(scope,product_id) REFERENCES inv_products(scope,id),
    FOREIGN KEY(scope,batch_id) REFERENCES inv_product_batches(scope,id),
    FOREIGN KEY(scope,serial_id) REFERENCES inv_product_serials(scope,id),
    UNIQUE(scope,location_id,product_id,tracking_key),
    CHECK(reserved >= 0),
    CHECK(blocked >= 0),
    CHECK(on_hand >= reserved + blocked)
) STRICT;

-- Sổ biến động
CREATE TABLE inv_stock_movements (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    inventory_id INTEGER NOT NULL,
    event_key TEXT NOT NULL,
    leg INTEGER NOT NULL,
    source_type TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_line TEXT NOT NULL,
    source_version TEXT NOT NULL,
    actor INTEGER NOT NULL,
    posted_at TEXT NOT NULL,
    effective_at TEXT NOT NULL,
    delta_hand INTEGER NOT NULL,
    delta_reserved INTEGER NOT NULL,
    delta_blocked INTEGER NOT NULL,
    delta_transit INTEGER NOT NULL,
    reason TEXT NOT NULL,
    reversal_id INTEGER,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    FOREIGN KEY(scope,reversal_id) REFERENCES inv_stock_movements(scope,id),
    UNIQUE(scope,event_key,leg),
    CHECK(leg > 0),
    CHECK(delta_hand <> 0 OR delta_reserved <> 0 OR delta_blocked <> 0 OR delta_transit <> 0)
) STRICT;

-- Phiếu nhập
CREATE TABLE inv_stock_receipts (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    warehouse_id INTEGER NOT NULL,
    received_at TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key)
) STRICT;

-- Chi tiết nhập
CREATE TABLE inv_stock_receipt_details (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    receipt_id INTEGER NOT NULL,
    line_no INTEGER NOT NULL,
    inventory_id INTEGER NOT NULL,
    uom TEXT NOT NULL,
    factor INTEGER NOT NULL,
    expected INTEGER NOT NULL,
    received INTEGER NOT NULL,
    accepted INTEGER NOT NULL,
    rejected INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,receipt_id) REFERENCES inv_stock_receipts(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    CHECK(factor > 0),
    UNIQUE(scope,receipt_id,line_no),
    CHECK(expected >= 0),
    CHECK(received >= 0),
    CHECK(accepted >= 0),
    CHECK(rejected >= 0),
    CHECK(accepted + rejected = received)
) STRICT;

-- Phiếu chuyển
CREATE TABLE inv_stock_transfers (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    from_wh INTEGER NOT NULL,
    to_wh INTEGER NOT NULL,
    sent_at TEXT,
    received_at TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,from_wh) REFERENCES inv_warehouses(scope,id),
    FOREIGN KEY(scope,to_wh) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key)
) STRICT;

-- Chi tiết chuyển
CREATE TABLE inv_stock_transfer_details (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    transfer_id INTEGER NOT NULL,
    line_no INTEGER NOT NULL,
    from_inv INTEGER NOT NULL,
    to_inv INTEGER NOT NULL,
    sent INTEGER NOT NULL,
    received INTEGER NOT NULL,
    disputed INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,transfer_id) REFERENCES inv_stock_transfers(scope,id),
    FOREIGN KEY(scope,from_inv) REFERENCES inv_inventories(scope,id),
    FOREIGN KEY(scope,to_inv) REFERENCES inv_inventories(scope,id),
    CHECK(sent > 0),
    UNIQUE(scope,transfer_id,line_no),
    CHECK(from_inv <> to_inv),
    CHECK(received >= 0),
    CHECK(disputed >= 0),
    CHECK(received + disputed <= sent)
) STRICT;

-- Yêu cầu giữ
CREATE TABLE inv_reservations (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    warehouse_id INTEGER NOT NULL,
    expires_at TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key)
) STRICT;

-- Chi tiết giữ
CREATE TABLE inv_reservation_details (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    reservation_id INTEGER NOT NULL,
    line_no INTEGER NOT NULL,
    inventory_id INTEGER NOT NULL,
    uom TEXT NOT NULL,
    factor INTEGER NOT NULL,
    requested INTEGER NOT NULL,
    held INTEGER NOT NULL,
    released INTEGER NOT NULL,
    issued INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,reservation_id) REFERENCES inv_reservations(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    CHECK(factor > 0),
    CHECK(requested > 0),
    UNIQUE(scope,reservation_id,line_no),
    CHECK(held >= 0),
    CHECK(held <= requested),
    CHECK(released >= 0),
    CHECK(issued >= 0),
    CHECK(issued + released <= held)
) STRICT;

-- Phiếu xuất
CREATE TABLE inv_stock_issues (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    warehouse_id INTEGER NOT NULL,
    issued_at TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key)
) STRICT;

-- Chi tiết xuất
CREATE TABLE inv_stock_issue_details (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    issue_id INTEGER NOT NULL,
    reservation_line INTEGER NOT NULL,
    line_no INTEGER NOT NULL,
    inventory_id INTEGER NOT NULL,
    uom TEXT NOT NULL,
    factor INTEGER NOT NULL,
    issued INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,issue_id) REFERENCES inv_stock_issues(scope,id),
    FOREIGN KEY(scope,reservation_line) REFERENCES inv_reservation_details(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    CHECK(factor > 0),
    CHECK(issued > 0),
    UNIQUE(scope,issue_id,line_no)
) STRICT;

-- Hàng trả theo dòng
CREATE TABLE inv_stock_returns (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    issue_line INTEGER,
    inventory_id INTEGER NOT NULL,
    qty INTEGER NOT NULL,
    inspection TEXT NOT NULL,
    decision TEXT,
    approved_by INTEGER,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,issue_line) REFERENCES inv_stock_issue_details(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    CHECK(qty > 0),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key),
    CHECK((issue_line IS NOT NULL OR status = 'quarantine')),
    CHECK(reason IS NOT NULL)
) STRICT;

-- Lần dự báo
CREATE TABLE inv_demand_forecasts (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    warehouse_id INTEGER NOT NULL,
    requester INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    snapshot_hash TEXT NOT NULL,
    source_version TEXT NOT NULL,
    schema_version TEXT NOT NULL,
    cutoff TEXT NOT NULL,
    model_version TEXT NOT NULL,
    checkpoint_hash TEXT NOT NULL,
    job_ref TEXT NOT NULL,
    status TEXT NOT NULL,
    error_code TEXT,
    horizon_set TEXT NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,request_key)
) STRICT;

-- Kết quả dự báo
CREATE TABLE inv_forecast_results (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    forecast_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    weeks INTEGER NOT NULL,
    target_week TEXT NOT NULL,
    p10 INTEGER NOT NULL,
    p50 INTEGER NOT NULL,
    p90 INTEGER NOT NULL,
    censored INTEGER NOT NULL,
    decision TEXT,
    reviewer INTEGER,
    decided_at TEXT,
    reason TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,forecast_id) REFERENCES inv_demand_forecasts(scope,id),
    FOREIGN KEY(scope,product_id) REFERENCES inv_products(scope,id),
    UNIQUE(scope,forecast_id,product_id,weeks,target_week),
    CHECK(weeks IN (4,8,12)),
    CHECK(p10 <= p50 AND p50 <= p90),
    CHECK(censored IN (0,1))
) STRICT;

-- Đợt kiểm kê
CREATE TABLE inv_stock_counts (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    warehouse_id INTEGER NOT NULL,
    scope_ref TEXT NOT NULL,
    snapshot_at TEXT NOT NULL,
    cutoff_rule TEXT NOT NULL,
    last_movement INTEGER,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    FOREIGN KEY(scope,last_movement) REFERENCES inv_stock_movements(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key)
) STRICT;

-- Lần đếm
CREATE TABLE inv_stock_count_details (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    count_id INTEGER NOT NULL,
    inventory_id INTEGER NOT NULL,
    attempt INTEGER NOT NULL,
    snapshot_qty INTEGER NOT NULL,
    delta INTEGER NOT NULL,
    counted INTEGER NOT NULL,
    counted_at TEXT NOT NULL,
    counter INTEGER NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,count_id) REFERENCES inv_stock_counts(scope,id),
    FOREIGN KEY(scope,inventory_id) REFERENCES inv_inventories(scope,id),
    CHECK(attempt > 0),
    UNIQUE(scope,count_id,inventory_id,attempt),
    CHECK(counted >= 0)
) STRICT;

-- Điều chỉnh
CREATE TABLE inv_stock_adjustments (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    code TEXT NOT NULL,
    source_ref TEXT NOT NULL,
    source_version INTEGER NOT NULL,
    status TEXT NOT NULL,
    actor INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    payload_hash TEXT NOT NULL,
    reason TEXT,
    original_ref TEXT,
    count_line INTEGER NOT NULL,
    approved_delta INTEGER NOT NULL,
    approver INTEGER,
    approved_at TEXT,
    movement_id INTEGER,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,count_line) REFERENCES inv_stock_count_details(scope,id),
    FOREIGN KEY(scope,movement_id) REFERENCES inv_stock_movements(scope,id),
    UNIQUE(scope,code),
    UNIQUE(scope,request_key),
    UNIQUE(scope,count_line),
    CHECK(reason IS NOT NULL),
    CHECK(status <> 'posted' OR (approver IS NOT NULL AND approved_at IS NOT NULL AND movement_id IS NOT NULL))
) STRICT;

-- Lần rà soát
CREATE TABLE inv_anomaly_detections (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    warehouse_id INTEGER NOT NULL,
    requester INTEGER NOT NULL,
    request_key TEXT NOT NULL,
    snapshot_hash TEXT NOT NULL,
    source_version TEXT NOT NULL,
    schema_version TEXT NOT NULL,
    cutoff TEXT NOT NULL,
    model_version TEXT NOT NULL,
    checkpoint_hash TEXT NOT NULL,
    job_ref TEXT NOT NULL,
    status TEXT NOT NULL,
    error_code TEXT,
    window_start TEXT NOT NULL,
    window_end TEXT NOT NULL,
    threshold_version TEXT NOT NULL,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,warehouse_id) REFERENCES inv_warehouses(scope,id),
    UNIQUE(scope,request_key),
    CHECK(window_end >= window_start)
) STRICT;

-- Cảnh báo
CREATE TABLE inv_anomaly_alerts (
    id INTEGER PRIMARY KEY,
    scope TEXT NOT NULL,
    version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
    detection_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    event_ref TEXT NOT NULL,
    score REAL NOT NULL,
    confidence REAL NOT NULL,
    indicator TEXT NOT NULL,
    evidence_ref TEXT NOT NULL,
    start_at TEXT NOT NULL,
    end_at TEXT NOT NULL,
    decision TEXT,
    reviewer INTEGER,
    decided_at TEXT,
    reason TEXT,
    UNIQUE(scope,id),
    FOREIGN KEY(scope,detection_id) REFERENCES inv_anomaly_detections(scope,id),
    FOREIGN KEY(scope,product_id) REFERENCES inv_products(scope,id),
    UNIQUE(scope,detection_id,product_id,event_ref),
    CHECK(end_at >= start_at),
    CHECK(confidence BETWEEN 0 AND 1)
) STRICT;
CREATE INDEX inv_history ON inv_stock_movements(scope,inventory_id,effective_at,id);
CREATE INDEX inv_trace ON inv_stock_movements(scope,source_type,source_ref,source_line);
CREATE VIEW inv_available AS SELECT scope,id,product_id,location_id,on_hand,reserved,blocked,
    on_hand - reserved - blocked AS available FROM inv_inventories;
COMMIT;
