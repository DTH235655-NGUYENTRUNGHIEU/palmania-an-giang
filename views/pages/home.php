<?php
declare(strict_types=1);
use App\Core\Security;
?>
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title><?= Security::e($appName) ?> — Khởi tạo hệ thống</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background: #F5EFE4; color: #1E4D2B; margin: 0; padding: 32px; }
    .wrap { max-width: 960px; margin: 0 auto; }
    .badge { display: inline-block; padding: 4px 10px; border-radius: 999px; font-size: 13px; font-weight: 600; background: #1E4D2B; color: #F5EFE4; }
    .card-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 16px; margin-top: 24px; }
    .card { background: #fff; border: 1px solid #A8C49A; border-radius: 12px; padding: 16px; }
    .price { color: #7A4A1F; font-weight: 700; margin-top: 8px; }
    .status-err { background: #fee2e2; color: #991b1b; padding: 12px; border-radius: 8px; margin-top: 16px; }
  </style>
</head>
<body>
  <div class="wrap">
    <span class="badge">Palmania An Giang — Modular PHP 8 + MySQL 8</span>
    <h1>Hệ thống đã sẵn sàng trên WampServer</h1>
    <p>Trạng thái CSDL: <strong><?= Security::e($dbStatus) ?></strong> | Kiểm tra JSON: <a href="/health">/health</a> | API sản phẩm: <a href="/api/products">/api/products</a></p>

    <?php if ($dbStatus !== 'OK'): ?>
      <div class="status-err">Chưa kết nối được MySQL: <?= Security::e($dbStatus) ?>. Hãy kiểm tra file <code>.env</code> và đảm bảo đã import <code>database/schema/palmania_an_giang_mysql8.sql</code>.</div>
    <?php else: ?>
      <div class="card-grid">
        <?php foreach ($products as $item): ?>
          <div class="card">
            <strong><?= Security::e($item['name']) ?></strong>
            <p style="font-size: 14px; color: #4C7F49;"><?= Security::e($item['origin_region']) ?></p>
            <div class="price">Từ <?= number_format((int)$item['min_price_vnd'], 0, ',', '.') ?>đ (<?= (int)$item['variant_count'] ?> quy cách)</div>
          </div>
        <?php endforeach; ?>
      </div>
    <?php endif; ?>
  </div>
</body>
</html>
