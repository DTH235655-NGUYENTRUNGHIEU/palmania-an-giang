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
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Be+Vietnam+Pro:wght@400;500;600;700;800&family=Playfair+Display:wght@600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/assets/css/palmania.css">
</head>
<body>
  <div class="top-bar">
    Đặc sản OCOP 4 Sao Bảy Núi An Giang · Miễn phí giao hàng đơn từ 300.000₫ với mã <strong>FREESHIP</strong> · Giảm 10% mã <strong>PALMANIA10</strong>
  </div>

  <header class="site-header">
    <div class="container header-inner">
      <a href="/" class="brand-link">
        <svg width="38" height="38" viewBox="0 0 64 64" fill="none" aria-hidden="true">
          <path d="M32 30C27 18 14 14 8 18C15 19 23 23 28 32" fill="#1E4D2B"/>
          <path d="M32 30C22 14 26 6 32 4C38 6 42 14 32 30Z" fill="#4C7F49"/>
          <path d="M32 30C37 18 50 14 56 18C49 19 41 23 36 32" fill="#1E4D2B"/>
          <path d="M29 31H35L37 56H27L29 31Z" fill="#7A4A1F"/>
          <path d="M48 36C48 36 55 44 55 49C55 52.8 51.9 56 48 56C44.1 56 41 52.8 41 49C41 44 48 36 48 36Z" fill="#D4A017"/>
        </svg>
        <span class="brand-wordmark">
          <span class="brand-name">Palmania</span>
          <span class="brand-sub">An Giang · Thốt Nốt</span>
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
          <h4>Palmania An Giang</h4>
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
