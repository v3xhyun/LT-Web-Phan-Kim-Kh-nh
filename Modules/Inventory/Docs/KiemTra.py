"""Thử mô hình trên SQLite trong RAM. Chạy bằng Python 3 có SQLite >= 3.37."""
import sqlite3
from pathlib import Path
path = Path(__file__).resolve().parent
db = sqlite3.connect(':memory:')
def load(name):
    db.executescript((path / name).read_text(encoding='utf8'))
def scalar(sql):
    return db.execute(sql).fetchone()[0]
def expect(name,actual,wanted):
    if actual != wanted:
        raise RuntimeError((name,actual,wanted))
    print('Đạt |',name)
def reject(name,sql,kind):
    try:
        db.execute(sql)
    except sqlite3.IntegrityError as ex:
        if kind not in str(ex):
            raise
        print('Đạt |',name)
        return
    raise RuntimeError('Đáng lẽ phải từ chối '+name)
load('Schema.sql')
tables="SELECT count(*) FROM sqlite_master WHERE type='table' AND name LIKE 'inv_%'"
expect('Tạo đủ bảng',scalar(tables),24)
db.executescript("""
INSERT INTO inv_categories VALUES(1,'A',1,'DT','Điện tử',NULL);
INSERT INTO inv_products VALUES(1,'A',1,1,'SP01','Bàn phím','cái','none','PR-1');
INSERT INTO inv_warehouses VALUES(1,'A',1,'HN','Hà Nội','Asia/Ho_Chi_Minh'),(2,'A',1,'BN','Bắc Ninh','Asia/Ho_Chi_Minh');
INSERT INTO inv_warehouse_locations VALUES(1,'A',1,1,'K1','sale'),(2,'A',1,2,'K1','sale');
INSERT INTO inv_inventories VALUES(1,'A',1,1,1,NULL,NULL,'NONE',9,2,1),(2,'A',1,2,1,NULL,NULL,'NONE',0,0,0);
INSERT INTO inv_stock_receipts VALUES(1,'A',1,'PN01','PO01',1,'posted',1,'REQ1','hash',NULL,NULL,1,'2027-01-02');
INSERT INTO inv_stock_receipt_details VALUES(1,'A',1,1,1,1,'cái',1,10,10,9,1);
INSERT INTO inv_stock_movements VALUES(1,'A',1,1,'PN01',1,'receipt','PN01','1','1',1,'2027-01-01','2027-01-01',9,0,0,0,'Nhận 9',NULL);
INSERT INTO inv_stock_movements VALUES(2,'A',1,1,'HOLD01',1,'hold','DH01','1','1',1,'2027-01-02','2027-01-02',0,2,1,0,'Giữ 2 và khóa 1',NULL);
""")
expect('Khả dụng bằng 9 − 2 − 1',scalar('SELECT available FROM inv_available WHERE id=1'),6)
reject('Chặn vị trí khác đơn vị',"INSERT INTO inv_warehouse_locations VALUES(3,'B',1,1,'K2','sale')",'FOREIGN KEY')
reject('Chặn trùng vị thế',"INSERT INTO inv_inventories VALUES(3,'A',1,1,1,NULL,NULL,'NONE',0,0,0)",'UNIQUE')
reject('Chặn yêu cầu nhập lặp',"INSERT INTO inv_stock_receipts VALUES(2,'A',1,'PN02','PO01',1,'posted',1,'REQ1','hash',NULL,NULL,1,NULL)",'UNIQUE')
reject('Chặn lệch tổng kiểm nhận',"UPDATE inv_stock_receipt_details SET accepted=10",'CHECK')
reject('Chặn trùng bút toán',"UPDATE inv_stock_movements SET event_key='PN01' WHERE id=2",'UNIQUE')
reject('Chặn giữ vượt lượng sử dụng',"UPDATE inv_inventories SET reserved=9 WHERE id=1",'CHECK')
reject('Thiếu nguồn phải cách ly',"""INSERT INTO inv_stock_returns VALUES(1,'A',1,'RT1','UNKNOWN',1,'available',1,'RT1','h','Lỗi',NULL,NULL,1,1,'pending',NULL,NULL)""",'CHECK')
db.execute("INSERT INTO inv_stock_transfers VALUES(1,'A',1,'CK01','CK01',1,'sent',1,'CK01','h',NULL,NULL,1,2,NULL,NULL)")
db.execute("INSERT INTO inv_stock_transfer_details VALUES(1,'A',1,1,1,1,2,4,3,1)")
reject('Chặn nhận cộng chênh vượt lượng gửi','UPDATE inv_stock_transfer_details SET received=4','CHECK')
db.executescript("""
BEGIN;
UPDATE inv_inventories SET on_hand=5,version=2 WHERE id=1;
INSERT INTO inv_stock_movements VALUES(3,'A',1,1,'CK01',1,'transfer','CK01','1','1',1,'2027-01-02','2027-01-02',-4,0,0,4,'Gửi',NULL);
UPDATE inv_inventories SET on_hand=3,version=2 WHERE id=2;
INSERT INTO inv_stock_movements VALUES(4,'A',1,2,'CK01',2,'transfer','CK01','1','1',1,'2027-01-02','2027-01-02',3,0,0,-3,'Nhận',NULL);
COMMIT;
""")
expect('Tổng hàng tại hai kho và đang đi',scalar('SELECT sum(on_hand)+(SELECT sum(delta_transit) FROM inv_stock_movements) FROM inv_inventories'),9)
expect('Tái lập 3 thành phần số dư từ sổ',db.execute('SELECT inventory_id,sum(delta_hand),sum(delta_reserved),sum(delta_blocked) FROM inv_stock_movements GROUP BY inventory_id ORDER BY 1').fetchall(),db.execute('SELECT id,on_hand,reserved,blocked FROM inv_inventories ORDER BY 1').fetchall())
db.execute('BEGIN')
db.execute('UPDATE inv_inventories SET on_hand=15 WHERE id=1')
db.rollback()
expect('Hoàn tác giao dịch thử',scalar('SELECT on_hand FROM inv_inventories WHERE id=1'),5)
expect('Toàn vẹn tham chiếu',db.execute('PRAGMA foreign_key_check').fetchall(),[])
load('Rollback.sql')
expect('Gỡ bảng trên DB thử',scalar(tables),0)
load('Schema.sql')
expect('Dựng lại trên DB trống',scalar(tables),24)
