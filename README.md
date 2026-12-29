# Palmania An Giang — Website TMĐT (PHP 8 + MySQL 8)

Kiến trúc **Modular Monolith phân tầng (Modular Layered Architecture)** giúp thêm, sửa hoặc tắt/mở một chức năng mà không làm hỏng các chức năng khác.

## 1. Cài đặt nhanh trên WampServer (Windows 11)

1. Giải nén thư mục `palmania-an-giang` vào `C:\wamp64\www\palmania-an-giang`.
2. Sao chép `.env.example` thành `.env` và kiểm tra thông tin kết nối MySQL (`DB_DATABASE=palmania_ecommerce`).
3. Import file `database/schema/palmania_an_giang_mysql8.sql` vào **phpMyAdmin** (chọn server **MySQL 8.0+**).
4. Mở `http://localhost` trên WampServer → **Add a Virtual Host**:
   - Tên miền nội bộ: `palmania.local`
   - Đường dẫn (DocumentRoot): `C:/wamp64/www/palmania-an-giang/public` *(Bắt buộc trỏ vào `public/` để bảo vệ `.env` và `src/`)*.
   - Khởi động lại DNS trên WampServer, sau đó truy cập `http://palmania.local` và `http://palmania.local/health`.

## 2. Nguyên tắc bảo trì không gây lỗi dây chuyền

- **Mỗi nghiệp vụ là 1 module độc lập** trong `src/Modules/<TenModule>/` (gồm `Controller`, `Service`, `Repository`, `routes.php`).
- **Tắt/mở tính năng an toàn** qua `config/features.php` (Feature Flags).
- **Không gọi chéo bảng trực tiếp giữa các module:** Module `Order` chỉ gọi interface/service của `Inventory` và `Payment`, và phát sự kiện qua `EventBus` để các module phụ (gửi email, thống kê) tự lắng nghe.
- **Thêm cổng thanh toán mới** (MoMo, ZaloPay...) chỉ cần tạo class implement `PaymentGatewayInterface` trong `src/Modules/Payment/`.

## 3. Quy trình đẩy lên GitHub cho nhóm 5 người

```bash
git init
git branch -M main
git add .
git commit -m "chore: init Palmania modular PHP 8 + MySQL 8 architecture"
git remote add origin https://github.com/<username>/palmania-an-giang.git
git push -u origin main
```

- Tuyệt đối không commit file `.env` (đã chặn sẵn trong `.gitignore`).
- Mỗi tính năng tạo nhánh riêng từ `dev`: `feat/catalog`, `feat/cart-checkout`, `feat/vnpay-ipn`, `feat/qr-trace`, `feat/seo-blog`.
