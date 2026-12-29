-- =============================================================================
-- CƠ SỞ DỮ LIỆU THƯƠNG MẠI ĐIỆN TỬ: PALMANIA AN GIANG
-- Hệ quản trị: MySQL 8.0+ / MariaDB 10.6+ (WampServer Ready)
-- Engine: InnoDB | Charset: utf8mb4_unicode_ci | Tổng số: 19 bảng chuẩn 3NF
-- Tích hợp: Soft Delete, ON DELETE RESTRICT, Snapshot hóa đơn, FEFO + QR,
--           Idempotency, Chống Race Condition, Webhook Dedupe & Outbox Jobs.
-- =============================================================================

SET NAMES utf8mb4;
SET TIME_ZONE = '+07:00';
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS `palmania_ecommerce`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `palmania_ecommerce`;

-- Xóa bảng cũ theo thứ tự an toàn khi import lại trên môi trường local
DROP TABLE IF EXISTS `outbox_jobs`;
DROP TABLE IF EXISTS `webhook_events`;
DROP TABLE IF EXISTS `audit_logs`;
DROP TABLE IF EXISTS `posts`;
DROP TABLE IF EXISTS `reviews`;
DROP TABLE IF EXISTS `shipments`;
DROP TABLE IF EXISTS `payments`;
DROP TABLE IF EXISTS `order_items`;
DROP TABLE IF EXISTS `voucher_usages`;
DROP TABLE IF EXISTS `orders`;
DROP TABLE IF EXISTS `vouchers`;
DROP TABLE IF EXISTS `cart_items`;
DROP TABLE IF EXISTS `inventory_batches`;
DROP TABLE IF EXISTS `product_images`;
DROP TABLE IF EXISTS `product_variants`;
DROP TABLE IF EXISTS `products`;
DROP TABLE IF EXISTS `categories`;
DROP TABLE IF EXISTS `user_addresses`;
DROP TABLE IF EXISTS `users`;

-- =============================================================================
-- CỤM 1: NGƯỜI DÙNG, ĐỊA CHỈ & NHẬT KÝ BẢO MẬT (3 BẢNG)
-- =============================================================================

CREATE TABLE `users` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `email` VARCHAR(191) NOT NULL,
  `phone_encrypted` VARBINARY(255) NULL COMMENT 'SĐT mã hóa AES-256-GCM (NULL khi ẩn danh hóa NĐ13)',
  `phone_hash` CHAR(64) NULL COMMENT 'SHA-256 blind index để tìm kiếm SĐT không lộ plaintext',
  `password_hash` VARCHAR(255) NOT NULL COMMENT 'Băm Argon2id / Bcrypt',
  `full_name` VARCHAR(120) NOT NULL,
  `role` ENUM('customer', 'staff', 'admin') NOT NULL DEFAULT 'customer',
  `mfa_secret` VARBINARY(255) NULL COMMENT 'TOTP 2FA secret cho tài khoản Admin/Staff',
  `consent_nd13_at` TIMESTAMP NULL COMMENT 'Thời điểm khách đồng ý xử lý dữ liệu theo NĐ 13/2023/NĐ-CP',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Soft Delete / Ẩn danh hóa',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`),
  KEY `idx_users_phone_hash` (`phone_hash`),
  KEY `idx_users_role_active` (`role`, `is_active`, `deleted_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_addresses` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `recipient_name` VARCHAR(120) NOT NULL,
  `phone_encrypted` VARBINARY(255) NOT NULL,
  `province_code` VARCHAR(20) NOT NULL COMMENT 'Mã tỉnh/thành chuẩn API GHN/GHTK',
  `district_code` VARCHAR(20) NOT NULL,
  `ward_code` VARCHAR(20) NOT NULL,
  `address_detail_encrypted` VARBINARY(512) NOT NULL COMMENT 'Số nhà, đường mã hóa AES-256-GCM',
  `is_default` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_addr_user` (`user_id`, `is_default`),
  CONSTRAINT `fk_addr_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `audit_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `actor_id` BIGINT UNSIGNED NULL COMMENT 'NULL nếu là tác vụ hệ thống/Cron',
  `action` VARCHAR(100) NOT NULL COMMENT 'VD: ORDER_STATUS_UPDATE, VIEW_PII, PRICE_CHANGE',
  `target_table` VARCHAR(64) NOT NULL,
  `target_id` BIGINT UNSIGNED NULL,
  `old_value_json` JSON NULL,
  `new_value_json` JSON NULL,
  `ip_address` VARCHAR(45) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_audit_actor_time` (`actor_id`, `created_at`),
  KEY `idx_audit_target` (`target_table`, `target_id`),
  CONSTRAINT `fk_audit_actor` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 2: DANH MỤC, SẢN PHẨM & BIẾN THỂ (4 BẢNG)
-- =============================================================================

CREATE TABLE `categories` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `parent_id` BIGINT UNSIGNED NULL,
  `slug` VARCHAR(191) NOT NULL,
  `name` VARCHAR(120) NOT NULL,
  `description` VARCHAR(500) NULL,
  `sort_order` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_slug` (`slug`),
  KEY `idx_categories_parent` (`parent_id`),
  CONSTRAINT `fk_categories_parent` FOREIGN KEY (`parent_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `products` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `category_id` BIGINT UNSIGNED NOT NULL,
  `slug` VARCHAR(191) NOT NULL,
  `name` VARCHAR(200) NOT NULL,
  `badge` VARCHAR(60) NULL COMMENT 'VD: OCOP 4 Sao, Bán chạy #1',
  `ocop_star` TINYINT UNSIGNED NOT NULL DEFAULT 4,
  `origin_region` VARCHAR(150) NOT NULL COMMENT 'Tri Tôn / Tịnh Biên / Long Xuyên, An Giang',
  `gi_index_note` VARCHAR(100) NULL COMMENT 'Chỉ số đường huyết / ghi chú dinh dưỡng',
  `short_desc` VARCHAR(500) NOT NULL,
  `description` TEXT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Soft Delete - không xóa cứng sản phẩm đã bán',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_products_slug` (`slug`),
  KEY `idx_products_cat_active` (`category_id`, `is_active`, `deleted_at`),
  CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `product_variants` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `product_id` BIGINT UNSIGNED NOT NULL,
  `sku` VARCHAR(64) NOT NULL,
  `variant_name` VARCHAR(100) NOT NULL COMMENT 'VD: Hũ 250g, Chai 500ml, Hộp VIP',
  `price_vnd` INT UNSIGNED NOT NULL COMMENT 'Đơn vị VNĐ - tuyệt đối không dùng FLOAT',
  `compare_at_price_vnd` INT UNSIGNED NULL,
  `weight_gram` INT UNSIGNED NOT NULL COMMENT 'Khối lượng tính cước GHN/GHTK',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_variants_sku` (`sku`),
  KEY `idx_variants_product` (`product_id`, `is_active`, `deleted_at`),
  CONSTRAINT `fk_variants_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `product_images` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `product_id` BIGINT UNSIGNED NOT NULL,
  `image_url` VARCHAR(255) NOT NULL,
  `alt_text` VARCHAR(200) NOT NULL COMMENT 'Chuẩn SEO & Accessibility',
  `is_primary` TINYINT(1) NOT NULL DEFAULT 0,
  `sort_order` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_images_product` (`product_id`, `is_primary`, `sort_order`),
  CONSTRAINT `fk_images_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 3: TỒN KHO THEO LÔ FEFO & TRUY XUẤT NGUỒN GỐC QR (1 BẢNG)
-- =============================================================================

CREATE TABLE `inventory_batches` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `variant_id` BIGINT UNSIGNED NOT NULL,
  `batch_code` VARCHAR(64) NOT NULL COMMENT 'Mã lô in trên tem QR (VD: LOT-202612-TT01)',
  `harvest_source` VARCHAR(180) NOT NULL COMMENT 'Hộ/HTX cung cấp nguyên liệu Tri Tôn / Tịnh Biên',
  `mfg_date` DATE NOT NULL,
  `exp_date` DATE NOT NULL,
  `qty_initial` INT UNSIGNED NOT NULL,
  `qty_available` INT UNSIGNED NOT NULL DEFAULT 0,
  `qr_trace_url` VARCHAR(255) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_batches_code` (`batch_code`),
  KEY `idx_fefo` (`variant_id`, `exp_date`, `qty_available`),
  CONSTRAINT `chk_batch_qty_non_negative` CHECK (`qty_available` >= 0),
  CONSTRAINT `chk_batch_exp_after_mfg` CHECK (`exp_date` >= `mfg_date`),
  CONSTRAINT `fk_batches_variant` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 4: GIỎ HÀNG & KHUYẾN MÃI CHỐNG LẠM DỤNG (3 BẢNG)
-- =============================================================================

CREATE TABLE `cart_items` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `variant_id` BIGINT UNSIGNED NOT NULL,
  `quantity` INT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cart_user_variant` (`user_id`, `variant_id`),
  CONSTRAINT `chk_cart_qty_positive` CHECK (`quantity` > 0),
  CONSTRAINT `fk_cart_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cart_variant` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vouchers` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(40) NOT NULL,
  `discount_type` ENUM('percent', 'fixed', 'shipping') NOT NULL,
  `discount_value` INT UNSIGNED NOT NULL COMMENT 'Nếu percent thì 1..100; nếu fixed/shipping thì VNĐ',
  `max_discount_vnd` INT UNSIGNED NULL COMMENT 'Trần giảm tối đa cho voucher phần trăm',
  `min_order_vnd` INT UNSIGNED NOT NULL DEFAULT 0,
  `usage_limit` INT UNSIGNED NOT NULL DEFAULT 1000,
  `used_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `starts_at` DATETIME NOT NULL,
  `ends_at` DATETIME NOT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_vouchers_code` (`code`),
  KEY `idx_vouchers_active_time` (`is_active`, `starts_at`, `ends_at`),
  CONSTRAINT `chk_voucher_used_limit` CHECK (`used_count` <= `usage_limit`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 5: HÓA ĐƠN (ORDERS), CHI TIẾT SNAPSHOT, THANH TOÁN & VẬN CHUYỂN (4 BẢNG)
-- =============================================================================

CREATE TABLE `orders` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_code` VARCHAR(32) NOT NULL COMMENT 'Mã đơn công khai không đoán được (VD: PLM-20261229-8F3A)',
  `idempotency_key` CHAR(36) NULL COMMENT 'UUID từ client chống bấm đặt hàng nhiều lần',
  `user_id` BIGINT UNSIGNED NULL COMMENT 'NULLABLE hỗ trợ Guest Checkout và ẩn danh hóa NĐ13',
  `voucher_id` BIGINT UNSIGNED NULL,
  `recipient_name` VARCHAR(120) NOT NULL,
  `recipient_phone_encrypted` VARBINARY(255) NOT NULL,
  `shipping_address_encrypted` VARBINARY(512) NOT NULL,
  `subtotal_vnd` INT UNSIGNED NOT NULL,
  `discount_vnd` INT UNSIGNED NOT NULL DEFAULT 0,
  `shipping_fee_vnd` INT UNSIGNED NOT NULL DEFAULT 0,
  `total_vnd` INT UNSIGNED NOT NULL,
  `status` ENUM('PENDING_PAYMENT', 'PENDING', 'PACKING', 'SHIPPING', 'COMPLETED', 'CANCELLED', 'REFUNDED') NOT NULL DEFAULT 'PENDING',
  `expires_at` DATETIME NULL COMMENT 'Hết hạn giữ chỗ 15 phút cho đơn chờ thanh toán VNPay/MoMo',
  `cancel_reason` VARCHAR(255) NULL,
  `customer_note` VARCHAR(500) NULL,
  `archived_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Đánh dấu lưu trữ lạnh, không xóa cứng',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_orders_code` (`order_code`),
  UNIQUE KEY `uq_orders_idempotency` (`idempotency_key`),
  KEY `idx_orders_user_created` (`user_id`, `created_at`),
  KEY `idx_orders_status_expires` (`status`, `expires_at`),
  KEY `idx_orders_created_status` (`created_at`, `status`),
  CONSTRAINT `chk_orders_discount_valid` CHECK (`discount_vnd` <= `subtotal_vnd`),
  CONSTRAINT `chk_orders_total_math` CHECK (`total_vnd` = `subtotal_vnd` - `discount_vnd` + `shipping_fee_vnd`),
  CONSTRAINT `fk_orders_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_orders_voucher` FOREIGN KEY (`voucher_id`) REFERENCES `vouchers` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `voucher_usages` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `voucher_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NULL COMMENT 'NULL nếu khách mua vãng lai (Guest Checkout)',
  `phone_hash` CHAR(64) NOT NULL COMMENT 'SHA-256 SĐT người nhận chống dùng lại mã nhiều lần',
  `order_id` BIGINT UNSIGNED NOT NULL,
  `used_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_voucher_user_once` (`voucher_id`, `user_id`),
  UNIQUE KEY `uq_voucher_phone_once` (`voucher_id`, `phone_hash`),
  KEY `idx_vu_order` (`order_id`),
  CONSTRAINT `fk_vu_voucher` FOREIGN KEY (`voucher_id`) REFERENCES `vouchers` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_vu_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_vu_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `order_items` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `variant_id` BIGINT UNSIGNED NOT NULL,
  `batch_id` BIGINT UNSIGNED NOT NULL COMMENT 'Lô FEFO đã trừ kho và giao cho khách',
  `product_name_snapshot` VARCHAR(200) NOT NULL COMMENT 'Chụp cứng tên SP lúc đặt',
  `variant_name_snapshot` VARCHAR(100) NOT NULL COMMENT 'Chụp cứng quy cách lúc đặt',
  `sku_snapshot` VARCHAR(64) NOT NULL,
  `batch_code_snapshot` VARCHAR(64) NOT NULL,
  `unit_price_vnd` INT UNSIGNED NOT NULL COMMENT 'Chụp cứng đơn giá lúc đặt',
  `quantity` INT UNSIGNED NOT NULL,
  `line_total_vnd` INT UNSIGNED NOT NULL COMMENT 'unit_price_vnd * quantity',
  PRIMARY KEY (`id`),
  KEY `idx_oi_order` (`order_id`),
  KEY `idx_oi_variant` (`variant_id`),
  KEY `idx_oi_batch` (`batch_id`),
  CONSTRAINT `chk_oi_qty_positive` CHECK (`quantity` > 0),
  CONSTRAINT `chk_oi_line_total_math` CHECK (`line_total_vnd` = `unit_price_vnd` * `quantity`),
  CONSTRAINT `fk_oi_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oi_variant` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oi_batch` FOREIGN KEY (`batch_id`) REFERENCES `inventory_batches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `payments` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `txn_type` ENUM('PAYMENT', 'REFUND') NOT NULL DEFAULT 'PAYMENT' COMMENT 'Hoàn tiền ghi dòng REFUND mới, không sửa dòng cũ',
  `provider` ENUM('COD', 'VNPAY', 'MOMO') NOT NULL,
  `provider_txn_id` VARCHAR(100) NULL COMMENT 'Mã giao dịch từ VNPay/MoMo (Idempotency)',
  `amount_vnd` INT UNSIGNED NOT NULL,
  `status` ENUM('UNPAID', 'PAID', 'FAILED', 'REFUNDED') NOT NULL DEFAULT 'UNPAID',
  `signature_verified` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 khi đã xác thực HMAC-SHA512 IPN',
  `paid_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payments_provider_txn` (`provider`, `txn_type`, `provider_txn_id`),
  KEY `idx_payments_order` (`order_id`, `status`),
  CONSTRAINT `fk_payments_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `shipments` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `carrier` ENUM('GHN', 'GHTK', 'LOCAL') NOT NULL DEFAULT 'GHN',
  `tracking_code` VARCHAR(64) NULL,
  `shipping_fee_vnd` INT UNSIGNED NOT NULL DEFAULT 0,
  `status` ENUM('READY', 'PICKED_UP', 'IN_TRANSIT', 'DELIVERED', 'RETURNED') NOT NULL DEFAULT 'READY',
  `shipped_at` TIMESTAMP NULL DEFAULT NULL,
  `delivered_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_shipments_tracking` (`carrier`, `tracking_code`),
  KEY `idx_shipments_order` (`order_id`),
  CONSTRAINT `fk_shipments_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 6: ĐÁNH GIÁ & BÀI VIẾT SEO/AEO (2 BẢNG)
-- =============================================================================

CREATE TABLE `reviews` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `product_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `order_id` BIGINT UNSIGNED NOT NULL COMMENT 'Bắt buộc đã mua hàng mới được đánh giá',
  `rating` TINYINT UNSIGNED NOT NULL,
  `comment` TEXT NULL,
  `is_approved` TINYINT(1) NOT NULL DEFAULT 1,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_review_order_product` (`order_id`, `product_id`, `user_id`),
  KEY `idx_reviews_product` (`product_id`, `is_approved`, `deleted_at`),
  CONSTRAINT `chk_review_rating` CHECK (`rating` BETWEEN 1 AND 5),
  CONSTRAINT `fk_reviews_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_reviews_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_reviews_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `posts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `author_id` BIGINT UNSIGNED NULL,
  `slug` VARCHAR(191) NOT NULL,
  `title` VARCHAR(220) NOT NULL,
  `meta_description` VARCHAR(320) NULL,
  `excerpt` VARCHAR(500) NULL,
  `content` LONGTEXT NOT NULL,
  `thumbnail_url` VARCHAR(255) NULL,
  `status` ENUM('draft', 'published') NOT NULL DEFAULT 'draft',
  `published_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_posts_slug` (`slug`),
  KEY `idx_posts_status_pub` (`status`, `published_at`),
  CONSTRAINT `fk_posts_author` FOREIGN KEY (`author_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- CỤM 7: HẠ TẦNG CHỐNG LỖI PRODUCTION — WEBHOOK DEDUPE & OUTBOX (2 BẢNG)
-- =============================================================================

CREATE TABLE `webhook_events` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `provider` ENUM('VNPAY', 'MOMO', 'GHN', 'GHTK') NOT NULL,
  `event_id` VARCHAR(128) NOT NULL COMMENT 'Mã giao dịch/sự kiện duy nhất từ đối tác',
  `payload_hash` CHAR(64) NOT NULL COMMENT 'SHA-256 của raw payload để phát hiện bất thường',
  `raw_payload` JSON NOT NULL,
  `status` ENUM('PROCESSING', 'PROCESSED', 'FAILED') NOT NULL DEFAULT 'PROCESSING',
  `received_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `processed_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_webhook_provider_event` (`provider`, `event_id`),
  KEY `idx_webhook_status` (`status`, `received_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `outbox_jobs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `event_type` VARCHAR(80) NOT NULL COMMENT 'VD: SEND_ORDER_EMAIL, CREATE_GHN_SHIPMENT',
  `payload_json` JSON NOT NULL,
  `status` ENUM('PENDING', 'PROCESSING', 'DONE', 'FAILED') NOT NULL DEFAULT 'PENDING',
  `retry_count` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `last_error` VARCHAR(500) NULL,
  `available_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_outbox_poll` (`status`, `available_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- DỮ LIỆU MẪU (SEED DATA) PHỤC VỤ CHẠY THỬ WAMPSERVER & TEST CASE COS913
-- =============================================================================

-- 1. Tài khoản mẫu (password_hash là placeholder dev; khi chạy PHP dùng password_hash(..., PASSWORD_ARGON2ID))
INSERT INTO `users` (`id`, `email`, `phone_encrypted`, `phone_hash`, `password_hash`, `full_name`, `role`, `consent_nd13_at`) VALUES
(1, 'admin@palmania-angiang.vn', UNHEX('DEADBEEF01'), SHA2('0918000001', 256), '$argon2id$v=19$m=65536,t=4,p=1$DEV_ADMIN_PLACEHOLDER', 'Quản Trị Viên Palmania', 'admin', NOW()),
(2, 'khachhang@example.com', UNHEX('DEADBEEF02'), SHA2('0909123412', 256), '$argon2id$v=19$m=65536,t=4,p=1$DEV_USER_PLACEHOLDER', 'Trần Ngọc Thảo', 'customer', NOW());

-- 2. Danh mục sản phẩm (4 danh mục)
INSERT INTO `categories` (`id`, `slug`, `name`, `description`, `sort_order`) VALUES
(1, 'duong-thot-not', 'Đường thốt nốt', 'Đường thốt nốt bột hữu cơ, đường chảy dẻo và đường viên gói lá truyền thống Tri Tôn - Tịnh Biên.', 1),
(2, 'mat-hoa-thot-not', 'Mật hoa & Trà thảo mộc', 'Mật hoa thốt nốt cô đặc nguyên chất chỉ số GI thấp và trà hoa thốt nốt Bảy Núi.', 2),
(3, 'dac-san-say-va-banh', 'Đặc sản sấy & Bánh', 'Thốt nốt sấy dẻo, hạt thốt nốt rim đường mật hoa và bánh bò thốt nốt nướng lò.', 3),
(4, 'hop-qua-ocop', 'Hộp quà OCOP', 'Bộ quà biếu đặc sản An Giang thiết kế cao cấp cho gia đình và doanh nghiệp.', 4);

-- 3. 10 sản phẩm đặc sản Palmania An Giang (đạt chuẩn >= 10 sản phẩm của COS913 SP2)
INSERT INTO `products` (`id`, `category_id`, `slug`, `name`, `badge`, `ocop_star`, `origin_region`, `gi_index_note`, `short_desc`) VALUES
(1, 1, 'duong-thot-not-bot-huu-co-tri-ton', 'Đường Thốt Nốt Bột Hữu Cơ Tri Tôn', 'OCOP 4 Sao', 4, 'Xã Châu Lăng, Tri Tôn, An Giang', 'GI ~35 (Thấp)', 'Kết tinh mịn tự nhiên từ mật hoa thốt nốt nguyên chất, tan nhanh, thơm caramel nhẹ.'),
(2, 2, 'mat-hoa-thot-not-co-dac-nguyen-chat', 'Mật Hoa Thốt Nốt Cô Đặc Nguyên Chất', 'Bán chạy #1', 4, 'Tịnh Biên, An Giang', 'GI ~35 (Thấp)', 'Cô đặc chân không giữ trọn khoáng chất Kali, Magie và Vitamin nhóm B.'),
(3, 1, 'duong-thot-not-chay-deo-tinh-bien', 'Đường Thốt Nốt Chảy Dẻo Tịnh Biên', 'Thủ công', 4, 'Xã An Cư, Tịnh Biên, An Giang', 'GI ~38', 'Đường sệt vàng óng đậm vị kho cá, nấu chè truyền thống miền Tây.'),
(4, 1, 'duong-thot-not-vien-goi-la-truyen-thong', 'Đường Thốt Nốt Viên Gói Lá Truyền Thống', 'Đặc sản', 4, 'Tri Tôn, An Giang', 'GI ~38', 'Từng khoanh đường thốt nốt nguyên chất bọc lá thốt nốt khô thơm mộc mạc.'),
(5, 3, 'thot-not-say-deo-vi-tu-nhien', 'Thốt Nốt Sấy Dẻo Vị Tự Nhiên', 'Healthy Snack', 4, 'Tri Tôn, An Giang', 'Không đường tinh luyện', 'Cơm thốt nốt non sấy lạnh giữ độ dẻo trong, ngọt thanh mát.'),
(6, 3, 'hat-thot-not-rim-duong-mat-hoa', 'Hạt Thốt Nốt Rim Đường Mật Hoa', 'Mới ra mắt', 4, 'Tịnh Biên, An Giang', 'Ngọt dịu tự nhiên', 'Thốt nốt non rim chậm cùng mật hoa cô đặc, ăn kèm sữa chua hoặc đá bào.'),
(7, 3, 'banh-bo-thot-not-nuong-lo-thu-cong', 'Bánh Bò Thốt Nốt Nướng Lò Thủ Công', 'Giao tươi', 4, 'TP. Long Xuyên, An Giang', 'Nướng mới mỗi sáng', 'Rễ tre tơi xốp, thơm lừng đường thốt nốt già và nước cốt dừa béo ngậy.'),
(8, 2, 'tra-hoa-thot-not-thao-moc-bay-nui', 'Trà Hoa Thốt Nốt Thảo Mộc Bảy Núi', 'Thanh nhiệt', 4, 'Núi Cấm, Tịnh Biên, An Giang', '0g Đường', 'Hương thảo mộc dịu nhẹ, hỗ trợ thư giãn và giấc ngủ sâu.'),
(9, 4, 'set-qua-ocop-tinh-hoa-bay-nui', 'Set Quà OCOP "Tinh Hoa Bảy Núi"', 'Quà biếu cao cấp', 4, 'Tri Tôn & Tịnh Biên, An Giang', 'Kèm thiệp & túi giấy', 'Gồm Mật hoa 250ml, Đường bột 250g, Thốt nốt sấy dẻo 200g và Đường gói lá.'),
(10, 4, 'combo-bep-gia-dinh-thot-not', 'Combo Bếp Gia Đình Thốt Nốt', 'Tiết kiệm 15%', 4, 'An Giang', 'Thay thế đường trắng', 'Bộ đôi Đường bột 500g + Đường chảy 350g + Mật hoa 250ml cho căn bếp lành mạnh.');

-- 4. Biến thể sản phẩm (21 SKU)
INSERT INTO `product_variants` (`id`, `product_id`, `sku`, `variant_name`, `price_vnd`, `weight_gram`) VALUES
(1, 1, 'PLM-DB-250', 'Hũ 250g', 89000, 380),
(2, 1, 'PLM-DB-500', 'Hũ 500g', 165000, 680),
(3, 1, 'PLM-DB-1000', 'Túi Zip 1kg', 295000, 1080),
(4, 2, 'PLM-MH-250', 'Chai 250ml', 125000, 450),
(5, 2, 'PLM-MH-500', 'Chai 500ml', 230000, 820),
(6, 3, 'PLM-DC-350', 'Hũ 350g', 72000, 480),
(7, 3, 'PLM-DC-700', 'Hũ 700g', 135000, 880),
(8, 4, 'PLM-DV-500', 'Cây 500g', 78000, 550),
(9, 4, 'PLM-DV-1000', 'Cây 1kg', 148000, 1080),
(10, 5, 'PLM-SD-200', 'Gói 200g', 95000, 240),
(11, 5, 'PLM-SD-500', 'Hộp 500g', 215000, 580),
(12, 6, 'PLM-RM-300', 'Hũ 300g', 85000, 430),
(13, 6, 'PLM-RM-500', 'Hũ 500g', 138000, 680),
(14, 7, 'PLM-BB-500', 'Ổ 500g', 98000, 550),
(15, 7, 'PLM-BB-1000', 'Ổ lớn 1kg', 185000, 1080),
(16, 8, 'PLM-TR-20', 'Hộp 20 túi lọc', 115000, 180),
(17, 8, 'PLM-TR-40', 'Hộp 40 túi lọc', 210000, 320),
(18, 9, 'PLM-GQ-STD', 'Hộp Tiêu Chuẩn', 385000, 1450),
(19, 9, 'PLM-GQ-VIP', 'Hộp VIP (5 món)', 540000, 2100),
(20, 10, 'PLM-CB-3', 'Combo 3 món', 315000, 1600),
(21, 10, 'PLM-CB-5', 'Combo 5 món', 495000, 2600);

-- 5. Lô hàng tồn kho FEFO & QR (Có sẵn lô tồn = 1 ở variant_id=1 để test Race Condition RC-01,
--    và 2 lô khác hạn dùng cho variant_id=2 để test ưu tiên xuất FEFO RC-02!)
INSERT INTO `inventory_batches` (`id`, `variant_id`, `batch_code`, `harvest_source`, `mfg_date`, `exp_date`, `qty_initial`, `qty_available`, `qr_trace_url`) VALUES
(1, 1, 'LOT-202612-TT01', 'HTX Thốt Nốt Châu Lăng, Tri Tôn', '2026-12-01', '2027-06-01', 50, 1, 'https://palmania-angiang.vn/trace/LOT-202612-TT01'),
(2, 2, 'LOT-202611-TT02', 'HTX Thốt Nốt Châu Lăng, Tri Tôn', '2026-11-10', '2027-02-10', 30, 5, 'https://palmania-angiang.vn/trace/LOT-202611-TT02'),
(3, 2, 'LOT-202612-TT03', 'HTX Thốt Nốt Châu Lăng, Tri Tôn', '2026-12-15', '2027-12-15', 40, 40, 'https://palmania-angiang.vn/trace/LOT-202612-TT03'),
(4, 3, 'LOT-202612-TT04', 'HTX Thốt Nốt Châu Lăng, Tri Tôn', '2026-12-05', '2027-12-05', 20, 15, 'https://palmania-angiang.vn/trace/LOT-202612-TT04'),
(5, 4, 'LOT-202611-TB08', 'Hộ Khmer Tịnh Biên', '2026-11-20', '2027-05-20', 40, 36, 'https://palmania-angiang.vn/trace/LOT-202611-TB08'),
(6, 5, 'LOT-202612-TB09', 'Hộ Khmer Tịnh Biên', '2026-12-01', '2027-06-01', 25, 19, 'https://palmania-angiang.vn/trace/LOT-202612-TB09'),
(7, 6, 'LOT-202612-AC03', 'Xã An Cư, Tịnh Biên', '2026-12-10', '2027-06-10', 60, 54, 'https://palmania-angiang.vn/trace/LOT-202612-AC03'),
(8, 7, 'LOT-202612-AC04', 'Xã An Cư, Tịnh Biên', '2026-12-10', '2027-06-10', 30, 22, 'https://palmania-angiang.vn/trace/LOT-202612-AC04'),
(9, 8, 'LOT-202611-TT12', 'Hộ truyền thống Tri Tôn', '2026-11-15', '2027-03-15', 35, 31, 'https://palmania-angiang.vn/trace/LOT-202611-TT12'),
(10, 9, 'LOT-202611-TT13', 'Hộ truyền thống Tri Tôn', '2026-11-15', '2027-03-15', 20, 18, 'https://palmania-angiang.vn/trace/LOT-202611-TT13'),
(11, 10, 'LOT-202612-SD04', 'Xưởng sấy lạnh Tri Tôn', '2026-12-12', '2027-04-12', 30, 27, 'https://palmania-angiang.vn/trace/LOT-202612-SD04'),
(12, 11, 'LOT-202612-SD05', 'Xưởng sấy lạnh Tri Tôn', '2026-12-12', '2027-04-12', 15, 12, 'https://palmania-angiang.vn/trace/LOT-202612-SD05'),
(13, 12, 'LOT-202612-RM02', 'Xưởng rim mật Tịnh Biên', '2026-12-18', '2027-02-18', 15, 9, 'https://palmania-angiang.vn/trace/LOT-202612-RM02'),
(14, 13, 'LOT-202612-RM03', 'Xưởng rim mật Tịnh Biên', '2026-12-18', '2027-02-18', 20, 14, 'https://palmania-angiang.vn/trace/LOT-202612-RM03'),
(15, 14, 'LOT-20261229-BB01', 'Lò bánh thủ công Long Xuyên', '2026-12-29', '2027-01-02', 20, 16, 'https://palmania-angiang.vn/trace/LOT-20261229-BB01'),
(16, 15, 'LOT-20261229-BB02', 'Lò bánh thủ công Long Xuyên', '2026-12-29', '2027-01-02', 10, 8, 'https://palmania-angiang.vn/trace/LOT-20261229-BB02'),
(17, 16, 'LOT-202610-TR05', 'Vùng thảo mộc Núi Cấm, Tịnh Biên', '2026-10-15', '2027-10-15', 40, 34, 'https://palmania-angiang.vn/trace/LOT-202610-TR05'),
(18, 17, 'LOT-202610-TR06', 'Vùng thảo mộc Núi Cấm, Tịnh Biên', '2026-10-15', '2027-10-15', 20, 17, 'https://palmania-angiang.vn/trace/LOT-202610-TR06'),
(19, 18, 'LOT-202612-GQ01', 'Xưởng đóng gói Palmania An Giang', '2026-12-15', '2027-06-15', 30, 25, 'https://palmania-angiang.vn/trace/LOT-202612-GQ01'),
(20, 19, 'LOT-202612-GQ02', 'Xưởng đóng gói Palmania An Giang', '2026-12-15', '2027-06-15', 15, 11, 'https://palmania-angiang.vn/trace/LOT-202612-GQ02'),
(21, 20, 'LOT-202612-CB03', 'Xưởng đóng gói Palmania An Giang', '2026-12-10', '2027-06-10', 35, 30, 'https://palmania-angiang.vn/trace/LOT-202612-CB03'),
(22, 21, 'LOT-202612-CB04', 'Xưởng đóng gói Palmania An Giang', '2026-12-10', '2027-06-10', 18, 14, 'https://palmania-angiang.vn/trace/LOT-202612-CB04');

-- 6. Mã khuyến mãi mẫu
INSERT INTO `vouchers` (`id`, `code`, `discount_type`, `discount_value`, `max_discount_vnd`, `min_order_vnd`, `usage_limit`, `used_count`, `starts_at`, `ends_at`) VALUES
(1, 'PALMANIA10', 'percent', 10, 100000, 0, 500, 1, '2026-01-01 00:00:00', '2027-12-31 23:59:59'),
(2, 'FREESHIP', 'shipping', 35000, 35000, 150000, 300, 0, '2026-01-01 00:00:00', '2027-12-31 23:59:59'),
(3, 'TETANGIANG', 'fixed', 30000, 30000, 300000, 200, 0, '2026-12-01 00:00:00', '2027-03-01 23:59:59');

-- 7. Một đơn hàng mẫu hoàn chỉnh (kèm snapshot order_items, payments, shipments)
INSERT INTO `orders` (`id`, `order_code`, `idempotency_key`, `user_id`, `voucher_id`, `recipient_name`, `recipient_phone_encrypted`, `shipping_address_encrypted`, `subtotal_vnd`, `discount_vnd`, `shipping_fee_vnd`, `total_vnd`, `status`) VALUES
(1, 'PLM-20261229-001', '11111111-2222-4333-8444-555555555555', 2, 1, 'Trần Ngọc Thảo', UNHEX('DEADBEEF02'), UNHEX('AABBCCDD01'), 510000, 51000, 0, 459000, 'COMPLETED');

INSERT INTO `voucher_usages` (`voucher_id`, `user_id`, `phone_hash`, `order_id`) VALUES (1, 2, SHA2('0909123412', 256), 1);

INSERT INTO `order_items` (`order_id`, `variant_id`, `batch_id`, `product_name_snapshot`, `variant_name_snapshot`, `sku_snapshot`, `batch_code_snapshot`, `unit_price_vnd`, `quantity`, `line_total_vnd`) VALUES
(1, 18, 19, 'Set Quà OCOP "Tinh Hoa Bảy Núi"', 'Hộp Tiêu Chuẩn', 'PLM-GQ-STD', 'LOT-202612-GQ01', 385000, 1, 385000),
(1, 4, 5, 'Mật Hoa Thốt Nốt Cô Đặc Nguyên Chất', 'Chai 250ml', 'PLM-MH-250', 'LOT-202611-TB08', 125000, 1, 125000);

INSERT INTO `payments` (`order_id`, `txn_type`, `provider`, `provider_txn_id`, `amount_vnd`, `status`, `signature_verified`, `paid_at`) VALUES
(1, 'PAYMENT', 'VNPAY', 'VNP2026122909150001', 459000, 'PAID', 1, NOW());

INSERT INTO `shipments` (`order_id`, `carrier`, `tracking_code`, `shipping_fee_vnd`, `status`, `shipped_at`, `delivered_at`) VALUES
(1, 'GHN', 'GHN-AG-20261229-881', 0, 'DELIVERED', NOW(), NOW());

-- 8. 5 bài viết SEO khung (phục vụ SP2 & SP5 trong COS913)
INSERT INTO `posts` (`author_id`, `slug`, `title`, `meta_description`, `content`, `status`, `published_at`) VALUES
(1, 'duong-thot-not-co-tot-cho-nguoi-an-kieng-khong', 'Đường thốt nốt có tốt cho người ăn kiêng không? Giải đáp chỉ số GI', 'Tìm hiểu chỉ số đường huyết GI ~35 của đường thốt nốt nguyên chất Tri Tôn An Giang và cách dùng hợp lý.', 'Nội dung bài viết chuẩn SEO về đường thốt nốt nguyên chất...', 'published', NOW()),
(1, 'cach-phan-biet-mat-hoa-thot-not-nguyen-chat', '5 cách phân biệt mật hoa thốt nốt nguyên chất và mật pha đường mía', 'Hướng dẫn kiểm tra màu sắc, mùi thơm, độ sánh và mã QR truy xuất nguồn gốc mật hoa thốt nốt An Giang.', 'Nội dung bài viết hướng dẫn chọn mật hoa thốt nốt...', 'published', NOW()),
(1, 'qua-bieu-ocop-an-giang-tang-doi-tac', 'Gợi ý set quà biếu OCOP An Giang tinh tế tặng đối tác và gia đình', 'Khám phá hộp quà đặc sản thốt nốt Bảy Núi chuẩn OCOP 4 sao, thiết kế sang trọng, giao hàng toàn quốc.', 'Nội dung bài viết quà biếu đặc sản An Giang...', 'published', NOW()),
(1, 'cach-lam-banh-bo-thot-not-re-tre-chuan-vi-bay-nui', 'Bí quyết làm bánh bò thốt nốt rễ tre mềm xốp chuẩn vị An Giang', 'Công thức pha bột, ủ men và chọn đường thốt nốt chảy giúp bánh bò thơm lừng, lên rễ tre đẹp mắt.', 'Nội dung hướng dẫn làm bánh bò thốt nốt...', 'published', NOW()),
(1, 'hanh-trinh-thu-hoach-mat-hoa-thot-not-tri-ton', 'Hành trình thu hoạch mật hoa thốt nốt lúc bình minh tại vùng Bảy Núi', 'Câu chuyện nghề leo cây thốt nốt truyền thống của bà con Khmer Tri Tôn và quy trình kiểm định FEFO tại Palmania.', 'Nội dung kể chuyện thương hiệu Palmania An Giang...', 'published', NOW());

SET FOREIGN_KEY_CHECKS = 1;