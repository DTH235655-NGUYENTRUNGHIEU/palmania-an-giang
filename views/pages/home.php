<?php
declare(strict_types=1);
use App\Core\Security;
use App\Modules\Catalog\CatalogService;
?>

<section class="hero">
  <img src="/assets/images/hero-bay-nui.jpg" alt="Cánh đồng thốt nốt Bảy Núi An Giang lúc hoàng hôn" class="hero-bg">
  <div class="hero-overlay"></div>
  <div class="hero-content">
    <span class="hero-kicker">OCOP 4 Sao · Tri Tôn &amp; Tịnh Biên</span>
    <h1>Tinh Hoa Ngọt Lành Từ Cây Thốt Nốt An Giang</h1>
    <p>Thu hoạch mật hoa tươi lúc bình minh, cô đặc thủ công giữ trọn chỉ số đường huyết thấp (GI ~35). Mỗi sản phẩm đều gắn mã QR truy xuất từng lô FEFO.</p>
    <div class="hero-cta-group">
      <a href="#san-pham" class="btn-primary">Khám phá 10 đặc sản</a>
      <a href="/?cat=hop-qua-ocop#san-pham" class="btn-outline-light">Xem Hộp Quà Biếu OCOP</a>
    </div>
  </div>
</section>

<section class="trust-grid" aria-label="Cam kết chất lượng">
  <div class="trust-item">
    <strong>Xuất kho chuẩn FEFO</strong>
    <span>Tự động ưu tiên lô tươi mới, hiển thị rõ hạn dùng trước khi đặt.</span>
  </div>
  <div class="trust-item">
    <strong>Truy xuất nguồn gốc QR</strong>
    <span>Biết rõ hộ/HTX thu hoạch tại Tri Tôn, Tịnh Biên ngay trên từng hũ.</span>
  </div>
  <div class="trust-item">
    <strong>Chỉ số GI ~35 tự nhiên</strong>
    <span>Không pha đường tinh luyện, giàu khoáng chất Kali &amp; Magie.</span>
  </div>
  <div class="trust-item">
    <strong>Thanh toán an toàn</strong>
    <span>Hỗ trợ COD toàn quốc và cổng VNPay Sandbox xác thực chữ ký.</span>
  </div>
</section>

<section id="san-pham">
  <div class="section-head">
    <div>
      <h2 class="section-title">Đặc Sản Thốt Nốt Palmania</h2>
      <p class="section-sub">Dữ liệu sản phẩm, giá bán và tồn kho FEFO đang đọc trực tiếp từ MySQL 8.</p>
    </div>
    <?php if ($keyword !== ''): ?>
      <a href="/#san-pham" class="pill">Xóa từ khóa "<?= Security::e($keyword) ?>" ✕</a>
    <?php endif; ?>
  </div>

  <div class="filter-pills">
    <a href="/#san-pham" class="pill <?= $activeCategory === '' ? 'active' : '' ?>">Tất cả (10)</a>
    <?php foreach ($categories as $cat): ?>
      <a href="/?cat=<?= Security::e($cat['slug']) ?>#san-pham"
         class="pill <?= $activeCategory === $cat['slug'] ? 'active' : '' ?>">
        <?= Security::e($cat['name']) ?> (<?= (int) $cat['product_count'] ?>)
      </a>
    <?php endforeach; ?>
  </div>

  <?php if (empty($products)): ?>
    <div style="background:#fff; padding:32px; border-radius:16px; text-align:center;">
      <p style="margin:0 0 12px;">Không tìm thấy sản phẩm phù hợp với bộ lọc hiện tại.</p>
      <a href="/#san-pham" class="btn-primary">Xem lại toàn bộ sản phẩm</a>
    </div>
  <?php else: ?>
    <div class="product-grid">
      <?php foreach ($products as $item): ?>
        <?php $stock = (int) $item['total_stock']; ?>
        <article class="product-card">
          <a href="/san-pham/<?= Security::e($item['slug']) ?>" class="product-thumb">
            <img src="<?= Security::e($item['image_url']) ?>" alt="<?= Security::e($item['name']) ?>" loading="lazy">
            <?php if (!empty($item['badge'])): ?>
              <span class="product-badge"><?= Security::e($item['badge']) ?></span>
            <?php endif; ?>
          </a>
          <div class="product-body">
            <div class="product-meta"><?= Security::e($item['origin_region']) ?> · <?= (int) $item['variant_count'] ?> quy cách</div>
            <h3 class="product-title">
              <a href="/san-pham/<?= Security::e($item['slug']) ?>"><?= Security::e($item['name']) ?></a>
            </h3>
            <p class="product-desc"><?= Security::e($item['short_desc']) ?></p>
            <div class="product-footer">
              <span class="product-price">Từ <?= CatalogService::formatVnd((int) $item['min_price_vnd']) ?></span>
              <span class="stock-chip <?= $stock <= 5 ? 'low' : '' ?>">
                <?= $stock > 0 ? 'Còn ' . $stock . ' sp' : 'Tạm hết' ?>
              </span>
            </div>
          </div>
        </article>
      <?php endforeach; ?>
    </div>
  <?php endif; ?>
</section>

<?php if (!empty($posts)): ?>
<section id="cau-chuyen" class="blog-section">
  <div class="section-head">
    <div>
      <h2 class="section-title">Chuyện Nghề Thốt Nốt &amp; Kiến Thức Dinh Dưỡng</h2>
      <p class="section-sub">Bài viết chuẩn SEO đọc từ bảng <code>posts</code> (phục vụ SP2 &amp; SP5 COS913).</p>
    </div>
  </div>
  <div class="blog-grid">
    <?php foreach ($posts as $post): ?>
      <article class="blog-card">
        <span style="font-size:12px; color:#7A4A1F; font-weight:700;">Cẩm nang Palmania</span>
        <h3><?= Security::e($post['title']) ?></h3>
        <p><?= Security::e($post['meta_description']) ?></p>
      </article>
    <?php endforeach; ?>
  </div>
</section>
<?php endif; ?>
