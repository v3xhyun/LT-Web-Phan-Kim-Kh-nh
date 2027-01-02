# Tuần 1 · Khởi tạo và kiểm tra dự án

Khánh · TV1 · Lớp 012012103107-ca2

## GitHub

[Repo nhóm](https://github.com/v3xhyun/LT-Web-Phan-Kim-Kh-nh) có nhánh mặc định main. Nhóm tích hợp ở develop. Khi kiểm tra công khai, đã thấy nhánh ca 2 và ba nhánh phân công dưới đây. Danh sách nhánh chưa chứng minh quyền ghi của từng tài khoản.

| Thành viên | Tên nhánh đã thấy | Phần phối hợp |
|---|---|---|
| Khánh | `feature/inventory-core-(TV1)` | Giao diện chung, sổ kho, nhập, chuyển, trả |
| Toàn | `feature/inventory-outbound-(TV2)` | Đặt giữ, xuất và dự báo |
| Thái Dương | `feature/inventory-stocktake-(-TV3)` | Kiểm kê, điều chỉnh và cảnh báo |

Chỉ chạy lệnh clone khi máy chưa có repo nhóm. Với bản clone đang dùng, mở PowerShell ở thư mục chứa artisan và bắt đầu từ bước kiểm tra.

~~~powershell
git clone --branch develop https://github.com/v3xhyun/LT-Web-Phan-Kim-Kh-nh.git Inventory-Team
Set-Location Inventory-Team
~~~

~~~powershell
git status -sb
git remote -v
git branch -avv
git ls-remote --heads origin
git log -5 --oneline -- Modules/Inventory
~~~

Origin của Khánh trỏ tới repo nhóm. Nếu chưa có upstream, thêm nguồn lớp cho thao tác fetch. Không thay remote đã cấu hình nếu chưa đối chiếu.

~~~powershell
git remote add upstream https://github.com/ChienNguyensrdn/project-php-hk1-2026.git
git fetch upstream 012012103107-ca2
~~~

Các thành viên phát triển trên fork cá nhân, mở PR về develop của nhóm. Khánh kiểm tra diff, mã yêu cầu, ca lỗi, quyền và tác động, sau đó tích hợp theo quy trình lớp. Tách PR dọn nhánh ca 2 khỏi PR bài nhóm. Không dùng PR từ toàn bộ develop để dọn bài cũ. Đường dẫn nhánh lớp cần tài khoản có quyền truy cập.

## Khởi tạo bản chạy trên máy mới

Bản nguồn ca 2 mã 340a50b có Laravel 13, PHP ^8.3, Dockerfile, docker-compose.yml, artisan và composer.lock. Không kèm .env.example. Docker Compose đọc .env cho app và worker. Dùng Docker Desktop với Linux containers. Tránh chạy lệnh khởi tạo khóa trên máy đã có dữ liệu.

~~~powershell
docker version
docker compose version
Test-Path .\artisan
Test-Path .\.env
git check-ignore .env
~~~

Chỉ với bản cài mới, trong thư mục gốc repo có .gitignore loại trừ .env, có thể tạo cấu hình thử theo compose. Khóa và mật khẩu sinh riêng trên máy. Khối này dừng nếu có .env. Hai cổng mặc định là 8080 và 3306. Dùng cơ sở dữ liệu riêng của nhóm.

~~~powershell
if (Test-Path .env) { throw "Máy đã có cấu hình. Giữ nguyên tệp hiện có." }
git check-ignore -q .env
if ($LASTEXITCODE -ne 0) { throw "Kiểm tra .gitignore trước." }
$bytes = New-Object byte[] 32
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes)
$rng.Dispose()
@(
 'APP_NAME="ERP Core"', 'APP_ENV=local', 'APP_DEBUG=false',
 ('APP_KEY=base64:' + [Convert]::ToBase64String($bytes)),
 'APP_URL=http://localhost:8080', 'APP_PORT=8080',
 'DB_CONNECTION=mysql', 'DB_HOST=db_mysql', 'DB_PORT=3306',
 'DB_DATABASE=erp_core', 'DB_USERNAME=erp',
 ('DB_PASSWORD=' + [guid]::NewGuid().ToString('N')),
 ('DB_ROOT_PASSWORD=' + [guid]::NewGuid().ToString('N')),
 'SESSION_DRIVER=database', 'QUEUE_CONNECTION=database', 'CACHE_STORE=file'
) | Set-Content -Encoding ASCII .env
~~~

Dockerfile sao chép thư mục build. Trước khi build trên máy riêng, bảo đảm .dockerignore có các dòng sau. Không đưa tệp cấu hình riêng của máy vào PR.

~~~text
.env
.env.*
.git
storage/app/private
vendor
node_modules
~~~

Sau khi kiểm tra cấu hình, thực hiện lần lượt. Nếu có lỗi, xem nguyên nhân trước khi tiếp tục.

~~~powershell
docker compose --profile mysql config --quiet
docker compose --profile mysql up -d --build db_mysql app
docker compose --profile mysql exec app php artisan config:clear
docker compose --profile mysql exec app php artisan migrate --seed
docker compose --profile mysql exec app php artisan modules:list
docker compose --profile mysql exec app php artisan route:list --path=modules/inventory -v
docker compose --profile mysql exec app php artisan examples:seed-students --per-module=2
docker compose --profile mysql up -d --no-build examples-worker
docker compose --profile mysql ps
~~~

Chỉ tạo tài khoản mẫu trên local. Đọc hướng dẫn STUDENT_ACCOUNTS.md tại gốc, đăng nhập tài khoản Inventory ở http://localhost:8080/login, mở http://localhost:8080/modules/inventory/examples. Kiểm tra bằng hai mẫu JSON ở Examples/fixtures.json. Kết thúc bằng `docker compose --profile mysql stop` để giữ volume.

## Tiêu chí xác minh sau khởi tạo

| Bước | Kết quả mong đợi |
|---|---|
| Danh sách module, route và worker | Có Inventory, prefix modules/inventory, hàng đợi examples hoạt động |
| Dữ liệu valid | Tồn 10, giữ 5, yêu cầu 4 còn 1. Trả passed và stock_changed=false |
| Dữ liệu needs_attention | Yêu cầu 6 khi còn 5. Trả needs_attention, tồn không đổi |
| Mở hai tab và lưu phiên bản cũ | HTTP 409, giữ phiên bản mới |
| Tài khoản khác mở URL cùng bản nháp | Không đọc được bản ghi kể cả khi truy vấn trạng thái |
| Tắt module hoặc thu hồi quyền trước khi chạy job | Không công bố kết quả |

Scanner trong app/Providers/ModuleServiceProvider.php bọc web và module.active:Inventory. Routes/web.php dẫn tới ví dụ. App Training đăng ký auth, can:access Inventory và ProtectExamples. Workflow chỉ tính snapshot, không khóa số dư hoặc ghi tồn thật. Ghi kết quả chạy máy nhóm, phiên bản Docker và mã commit vào PR khi đã thử.
