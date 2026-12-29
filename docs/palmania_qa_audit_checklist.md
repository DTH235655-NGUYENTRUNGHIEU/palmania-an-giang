# Bộ Tài Liệu Kiểm Thử & Audit Khách Quan — Palmania An Giang

Tài liệu này dùng để kiểm thử độc lập website thương mại điện tử **Palmania An Giang** (WampServer / PHP 8 / MySQL 8.0 InnoDB) trước khi bàn giao khách hàng hoặc nghiệm thu đồ án **COS913**, giúp phát hiện sớm lỗi logic, lỗi bảo mật và lỗi do chính mã nguồn AI sinh ra.

## 1. Quy tắc vàng để kiểm thử khách quan (Chống thiên vị xác nhận)

1. **Tách phiên chat hoàn toàn mới:** Không gửi mã nguồn vào lại cuộc trò chuyện đã tạo ra code đó. Không nhắc *"đây là code bạn vừa viết"*.

2. **Làm sạch dữ liệu nhạy cảm trước khi gửi:** Luôn xóa file `.env`, mật khẩu DB, khóa bí mật VNPay/MoMo và API key trước khi nén gửi đi.

3. **Kiểm tra theo từng lát cắt nhỏ (3 lượt):** Không gửi một lúc toàn bộ dự án; tách thành Lượt 1 (CSDL), Lượt 2 (Tiền & Tồn kho), Lượt 3 (Bảo mật & Giao diện).

4. **Lấy kết quả chạy thật làm chuẩn:** Mọi nhận định phải đối chiếu bằng kết quả chạy trực tiếp trên WampServer (HTTP status, PHP error log, kết quả `EXPLAIN` của MySQL, bảng dữ liệu trong phpMyAdmin).

## 2. Bộ Prompt Audit Đối Nghịch (Dùng trong phiên chat mới)

### Lượt 1 — Audit Cơ sở dữ liệu (`schema.sql` / `migrations/`)

```
Bạn là Database Architect & Security Auditor độc lập. Hãy kiểm tra file SQL dưới đây cho hệ thống TMĐT đặc sản thực phẩm (MySQL 8.0 InnoDB). Không khen, chỉ tập trung tìm lỗ hổng và sai sót:
1. Có bảng giao dịch nào dùng ON DELETE CASCADE gây mất lịch sử hóa đơn khi xóa sản phẩm/user không?
2. Có cột tiền nào dùng FLOAT/DOUBLE thay vì INT/BIGINT UNSIGNED không?
3. Các cột dùng trong WHERE của UPDATE/FOR UPDATE (variant_id, exp_date, order_code, provider_txn_id) đã có Index chưa?
4. Có bảng order_items nào thiếu snapshot giá/tên/SKU tại thời điểm mua không?
5. Có nguy cơ lộ PII (SĐT, địa chỉ) dạng plaintext hoặc thiếu bảng chống trùng webhook_events / voucher_usages không?
Trình bày theo bảng: Mức độ (Critical/High/Medium) | Bảng/Cột | Rủi ro thực tế | Câu SQL sửa.

```

### Lượt 2 — Audit Luồng Tiền, Tồn kho FEFO & Race Condition

```
Bạn là Senior Backend QA Engineer chuyên phá lỗi hệ thống thanh toán và tồn kho. Hãy kiểm tra các file OrderController, OrderService, InventoryRepository, VoucherService, VnpayIpnController sau:
1. Nếu kho còn 1 sản phẩm và 2 request POST /orders đến cách nhau 0.1 giây, code này có bị âm kho hoặc tạo 2 đơn thành công không?
2. Nếu giỏ hàng có nhiều sản phẩm, thứ tự khóa FOR UPDATE có nguy cơ gây Deadlock không?
3. Nếu client sửa price=0, quantity=-5, hoặc gửi trùng Idempotency-Key / bấm nút Thanh toán 5 lần, server xử lý ra sao?
4. Nếu VNPay gửi trùng IPN 3 lần hoặc giả mạo tham số Return URL, đơn có bị cập nhật sai trạng thái không?
5. Có lời gọi SMTP/API bên thứ ba nào nằm bên trong DB Transaction gây treo kết nối không?
Với mỗi lỗi, ghi rõ: File + Dòng code + Kịch bản tái hiện + Đoạn code sửa.

```

### Lượt 3 — Audit Bảo mật OWASP & WampServer

```
Bạn là Pentester thực hiện đánh giá OWASP Top 10 cho mã nguồn PHP/MySQL sau:
1. Kiểm tra 100% câu SQL có dùng Prepared Statements (PDO/Eloquent) không; có chỗ nào nối chuỗi trực tiếp vào ORDER BY / LIMIT / LIKE không?
2. Kiểm tra IDOR: khách hàng A có thể sửa order_id trên URL để xem/hủy đơn của khách hàng B không?
3. Kiểm tra XSS ở tên sản phẩm, đánh giá (reviews), ghi chú đơn hàng và CSRF ở mọi form POST/PUT/DELETE.
4. Kiểm tra cấu hình thư mục public/, .htaccess và phân quyền RBAC trên các route /admin/*.
Liệt kê từng lỗ hổng kèm PoC (cách khai thác thử) và bản vá.

```

## 3. Bảng 20 Test Case Thực Chiến Bắt Lỗi Production

Đánh dấu `PASS` chỉ khi hệ thống vượt qua đúng kết quả kỳ vọng trên môi trường chạy thật.

| Mã TC | Nhóm | Kịch bản kiểm thử (Thao tác phá lỗi) | Kết quả kỳ vọng bắt buộc | Trạng thái | 
| ----- | ----- | ----- | ----- | ----- | 
| **DB-01** | CSDL | Đổi giá sản phẩm A từ 165.000₫ lên 180.000₫ sau khi đã có đơn cũ. | Mở lại hóa đơn cũ vẫn hiện đúng 165.000₫ (nhờ snapshot `order_items`). | `[ ]` | 
| **DB-02** | CSDL | Admin bấm xóa sản phẩm đã từng có khách mua hàng. | Thực hiện Soft Delete (`deleted_at`), không lỗi FK, hóa đơn cũ vẫn xem được. | `[ ]` | 
| **DB-03** | CSDL | Thử chạy `DELETE FROM products WHERE id = 1` trực tiếp trong phpMyAdmin. | MySQL chặn lỗi ràng buộc `ON DELETE RESTRICT`. | `[ ]` | 
| **DB-04** | CSDL | Chạy `EXPLAIN` cho truy vấn chọn lô FEFO (`WHERE variant_id = ? ORDER BY exp_date ASC`). | Cột `key` sử dụng đúng Index (`idx_fefo`), không `Full Table Scan`. | `[ ]` | 
| **RC-01** | Kho & FEFO | Đặt tồn kho lô = `1`. Bắn 10 request `POST /orders` song song cùng lúc. | Chỉ **đúng 1 đơn** thành công, 9 đơn báo hết hàng, tồn kho cuối = `0` (không âm). | `[ ]` | 
| **RC-02** | Kho & FEFO | Có 2 lô cùng SKU: Lô 1 (HSD 02/2027), Lô 2 (HSD 08/2027). Đặt mua 1 cái. | Hệ thống tự động trừ tồn ở Lô 1 trước (đúng nguyên tắc FEFO). | `[ ]` | 
| **RC-03** | Kho & FEFO | Khách A đặt `[SP1, SP2]`, Khách B đặt `[SP2, SP1]` cùng mili-giây. | Không xảy ra Deadlock (hoặc tự retry thành công, không trả lỗi 500). | `[ ]` | 
| **RC-04** | Kho & FEFO | Khách chọn VNPay tạo đơn giữ chỗ rồi thoát trình duyệt không thanh toán. | Sau 15 phút, Cron Job đổi trạng thái `CANCELLED` và cộng trả tồn vào đúng `batch_id`. | `[ ]` | 
| **PAY-01** | Thanh toán | Gửi trùng request Webhook IPN VNPay 3 lần liên tiếp cùng `vnp_TxnRef`. | Chỉ ghi nhận thanh toán 1 lần, không gửi mail/tạo vận đơn 2 lần, vẫn trả HTTP `200`. | `[ ]` | 
| **PAY-02** | Thanh toán | Sửa tham số `vnp_Amount` hoặc `vnp_ResponseCode=00` trên Return URL. | Hệ thống từ chối cập nhật `PAID` do sai chữ ký HMAC-SHA512 / sai số tiền. | `[ ]` | 
| **PAY-03** | Thanh toán | Bấm liên tiếp nút "Xác nhận đặt hàng" 5 lần trong 1 giây (mạng chậm). | Nhờ `Idempotency-Key`, chỉ tạo đúng 1 đơn hàng duy nhất. | `[ ]` | 
| **PAY-04** | Thanh toán | Khách hủy hoặc hoàn trả đơn đã thanh toán. | Không xóa dòng `orders`; đổi status `REFUNDED`, thêm dòng `REFUND` ở `payments`. | `[ ]` | 
| **SEC-01** | Bảo mật | Dùng F12 / Burp Suite sửa `price: 1` hoặc `total: 0` khi gửi `POST /orders`. | Server bỏ qua giá client gửi, tự tính theo DB đúng giá thật. | `[ ]` | 
| **SEC-02** | Bảo mật | Gửi `quantity: -3` hoặc `quantity: 0` hoặc `quantity: "abc"`. | Server chặn ngay ở Validation, trả HTTP `422 Unprocessable Entity`. | `[ ]` | 
| **SEC-03** | Bảo mật | Áp 2 mã giảm giá cùng lúc hoặc gửi 5 request song song dùng mã giới hạn 1 lượt. | Chặn cộng dồn voucher; `voucher_usages` chỉ cho phép áp đúng 1 lần. | `[ ]` | 
| **SEC-04** | Bảo mật | Đăng nhập tài khoản Khách A, đổi URL sang xem/hủy đơn của Khách B (IDOR). | Server trả HTTP `403 Forbidden` hoặc `404 Not Found`. | `[ ]` | 
| **SEC-05** | Bảo mật | Nhập `<script>alert(1)</script>` vào ô đánh giá sản phẩm / ghi chú giao hàng. | Hiển thị dạng văn bản thuần đã escape, không thực thi JavaScript. | `[ ]` | 
| **SEC-06** | Bảo mật | Truy cập trực tiếp `http://palmania.local/.env` hoặc `/config/database.php`. | Trả HTTP `403` / `404` (vì DocumentRoot trỏ vào `public/`). | `[ ]` | 
| **OPS-01** | Vận hành | Tắt/chặn cổng SMTP gửi email rồi thử đặt hàng mới. | Đơn hàng vẫn tạo thành công tức thì; tác vụ gửi mail nằm chờ ở `outbox_jobs`. | `[ ]` | 
| **OPS-02** | Giao diện | Mở web ở kích thước di động (375px) & chạy Chrome Lighthouse. | Không tràn ngang, nút bấm rõ ràng, Console 0 lỗi đỏ, điểm SEO/Best Practices ≥ 90. | `[ ]` | 

## 4. Bộ Lệnh Kiểm Thử Tự Động Trên Máy WampServer

### 4.1. Bắn 10 request đặt hàng song song kiểm tra Race Condition (PowerShell)

Chạy lệnh sau khi đã chỉnh tồn kho của biến thể thử nghiệm về đúng `1`:

```
$url = "http://palmania.local/api/orders"
$body = '{"items":[{"variant_id":1,"quantity":1}],"payment_method":"COD"}'
$jobs = 1..10 | ForEach-Object {
    Start-Job -ScriptBlock {
        param($u, $b)
        try {
            $res = Invoke-WebRequest -Uri $u -Method POST -Body $b -ContentType "application/json" -UseBasicParsing
            return "$($res.StatusCode): $($res.Content)"
        } catch {
            return "ERR: $($_.Exception.Message)"
        }
    } -ArgumentList $url, $body
}
$jobs | Wait-Job | Receive-Job

```

**Tiêu chí đạt:** Đúng 1 job trả về `200/201`, 9 job còn lại báo hết hàng (`409/422`), kiểm tra bảng `inventory_batches` thấy `qty_available = 0`.

### 4.2. Kiểm tra sửa giá từ Client bằng cURL

```
curl -X POST http://palmania.local/api/orders \
  -H "Content-Type: application/json" \
  -d '{"items":[{"variant_id":1,"quantity":1,"price":100}],"total":100,"payment_method":"COD"}'

```

**Tiêu chí đạt:** Kiểm tra bảng `orders` trong phpMyAdmin, `total_vnd` phải bằng giá thật trong `product_variants` (+ phí ship), tuyệt đối không phải `100`.

### 4.3. Kiểm tra lỗi tĩnh PHP & hiệu năng SQL

```
# Quét lỗi kiểu dữ liệu và biến rỗng trong toàn bộ thư mục src/
vendor/bin/phpstan analyse src --level=6

# Kiểm tra không lộ file nhạy cảm qua VirtualHost
curl -I http://palmania.local/.env

```

## 5. Mẫu Nhật Ký Lỗi & Khắc Phục (Dùng kèm hồ sơ nghiệm thu COS913)

Ghi nhận lại mỗi lỗi tìm được trong quá trình tự kiểm thử để chứng minh quy trình kiểm soát chất lượng thực tế:

| Ngày | Mã lỗi | Mã TC liên quan | Mô tả lỗi phát hiện | Nguyên nhân gốc | Cách khắc phục & Commit | Kết quả kiểm lại | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| `YYYY-MM-DD` | `BUG-01` | `RC-01` | *(Ví dụ: 2 đơn cùng đặt được hũ cuối)* | *(Thiếu `FOR UPDATE` trong Transaction)* | *(Thêm `FOR UPDATE` + `INT UNSIGNED`)* | `PASS` | 
| `YYYY-MM-DD` | `BUG-02` | `PAY-01` | *(Ghi nhận lỗi thực tế tại đây)* | *(...)* | *(...)* | `[ ]` | 
