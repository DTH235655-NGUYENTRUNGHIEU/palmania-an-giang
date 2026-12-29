<?php
declare(strict_types=1);
use App\Core\Security;
$pageTitle = $pageTitle ?? 'Palmania An Giang — Tinh Hoa Từ Cây Thốt Nốt';
$metaDesc = $metaDesc ?? 'Đặc sản đường thốt nốt và mật hoa thốt nốt nguyên chất vùng Bảy Núi, An Giang.';
$keyword = $keyword ?? '';
?>
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title><?= Security::e($pageTitle) ?></title>
  <meta name="description" content="<?= Security::e($metaDesc) ?>">
  <link rel="icon" type="image/png" href="/assets/images/favicon.png">
  <meta property="og:image" content="/assets/images/logo-palmania-card.png">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Be+Vietnam+Pro:wght@400;500;600;700;800&family=Lora:wght@600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/assets/css/palmania.css?v=1.2">
</head>
<body>
  <div class="top-bar">
    Đặc sản OCOP 4 Sao Bảy Núi An Giang · Miễn phí giao hàng đơn từ 300.000₫ với mã <strong>FREESHIP</strong> · Giảm 10% mã <strong>PALMANIA10</strong>
  </div>

  <header class="site-header">
    <div class="container header-inner">
      <a href="/" class="brand-link" aria-label="Palmania An Giang — Trang chủ">
        <img src="/assets/images/logo-palmania-mark.png" alt="Logo cây thốt nốt Palmania An Giang" class="brand-mark-img" width="37" height="42">
        <span class="brand-wordmark">
          <span class="brand-name">Palmania</span>
          <span class="brand-sub">An Giang</span>
        </span>
      </a>

      <nav class="nav-links" aria-label="Điều hướng chính">
        <a href="/#san-pham">Sản phẩm</a>
        <a href="/?cat=hop-qua-ocop#san-pham">Hộp quà OCOP</a>
        <a href="/#cau-chuyen">Kiến thức &amp; SEO</a>
        <a href="/health" target="_blank" rel="noopener">Trạng thái DB</a>
      </nav>

      <div class="header-actions">
        <form class="search-form" method="get" action="/#san-pham">
          <input type="search" name="q" value="<?= Security::e($keyword) ?>" placeholder="Tìm mật hoa, đường bột...">
          <button type="submit">Tìm</button>
        </form>
        <a href="/#san-pham" class="btn-cart" title="Giỏ hàng sẽ nối ở module Cart">
          Giỏ hàng (<span id="nav-cart-count">0</span>)
        </a>
      </div>
    </div>
  </header>

  <main class="container">
    <?= $content ?>
  </main>

  <footer class="site-footer">
    <div class="container">
      <div class="footer-grid">
        <div>
          <a href="/" class="footer-logo-badge" aria-label="Palmania An Giang">
            <img src="/assets/images/logo-palmania-full.png" alt="Palmania An Giang — Tinh hoa từ cây thốt nốt">
          </a>
          <p style="font-size: 13.5px; margin: 0;">Tinh hoa từ cây thốt nốt vùng Bảy Núi (Tri Tôn – Tịnh Biên, An Giang). Cam kết nguyên chất 100%, xuất kho chuẩn FEFO và minh bạch mã QR truy xuất nguồn gốc từng lô.</p>
        </div>
        <div>
          <h4>Danh mục</h4>
          <ul>
            <li><a href="/?cat=duong-thot-not#san-pham">Đường thốt nốt hữu cơ</a></li>
            <li><a href="/?cat=mat-hoa-thot-not#san-pham">Mật hoa &amp; Trà thảo mộc</a></li>
            <li><a href="/?cat=dac-san-say-va-banh#san-pham">Đặc sản sấy &amp; Bánh bò</a></li>
            <li><a href="/?cat=hop-qua-ocop#san-pham">Hộp quà biếu OCOP</a></li>
          </ul>
        </div>
        <div>
          <h4>Chính sách</h4>
          <ul>
            <li><a href="#chinh-sach">Chính sách giao hàng &amp; FEFO</a></li>
            <li><a href="#chinh-sach">Chính sách đổi trả 7 ngày</a></li>
            <li><a href="#chinh-sach">Bảo mật dữ liệu (NĐ 13/2023)</a></li>
            <li><a href="/api/products" target="_blank" rel="noopener">API Danh mục (JSON)</a></li>
          </ul>
        </div>
        <div>
          <h4>Kênh kết nối</h4>
          <ul>
            <li><a href="#kenh">Facebook Fanpage Palmania</a></li>
            <li><a href="#kenh">TikTok Shop Palmania An Giang</a></li>
            <li><a href="#kenh">Gian hàng Shopee Mall OCOP</a></li>
            <li>Hotline: 0918 000 001 (Long Xuyên)</li>
          </ul>
        </div>
      </div>

      <div class="footer-bottom">
        <span>© <?= date('Y') ?> Palmania An Giang — Dự án TMĐT PHP 8 + MySQL 8 (Modular Layered Architecture).</span>
        <span>Chuẩn bảo vệ dữ liệu NĐ 13/2023/NĐ-CP · Xuất kho FEFO</span>
      </div>
    </div>
  </footer>
</body>
</html>
