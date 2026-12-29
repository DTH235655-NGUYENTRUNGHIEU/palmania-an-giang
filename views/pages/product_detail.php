<?php
declare(strict_types=1);
use App\Core\Security;
use App\Modules\Catalog\CatalogService;

$variants = $product['variants'] ?? [];
$first = $variants[0] ?? null;
?>

<nav class="breadcrumb" aria-label="Breadcrumb">
  <a href="/">Trang chủ</a>
  <span>/</span>
  <a href="/?cat=<?= Security::e($product['category_slug']) ?>#san-pham"><?= Security::e($product['category_name']) ?></a>
  <span>/</span>
  <strong><?= Security::e($product['name']) ?></strong>
</nav>

<section class="detail-grid">
  <div class="detail-gallery">
    <img src="<?= Security::e($product['image_url']) ?>" alt="<?= Security::e($product['name']) ?>">
  </div>

  <div>
    <div class="detail-badges">
      <span class="tag-ocop">OCOP <?= (int) $product['ocop_star'] ?> Sao</span>
      <?php if (!empty($product['gi_index_note'])): ?>
        <span class="tag-gi"><?= Security::e($product['gi_index_note']) ?></span>
      <?php endif; ?>
    </div>

    <h1 class="detail-title"><?= Security::e($product['name']) ?></h1>
    <div class="detail-origin">Vùng nguyên liệu: <?= Security::e($product['origin_region']) ?></div>

    <p class="detail-price" id="js-price">
      <?= $first ? CatalogService::formatVnd((int) $first['price_vnd']) : 'Liên hệ' ?>
    </p>

    <p style="margin:0 0 20px; color:#3D5143; font-size:14.5px;"><?= Security::e($product['short_desc']) ?></p>

    <?php if (!empty($variants)): ?>
      <div class="variant-group-label">Chọn quy cách đóng gói (<span id="js-sku"><?= Security::e($first['sku']) ?></span>):</div>
      <div class="variant-list" id="js-variant-list">
        <?php foreach ($variants as $idx => $v): ?>
          <button
            type="button"
            class="variant-btn <?= $idx === 0 ? 'active' : '' ?>"
            data-id="<?= (int) $v['id'] ?>"
            data-sku="<?= Security::e($v['sku']) ?>"
            data-price="<?= (int) $v['price_vnd'] ?>"
            data-weight="<?= (int) $v['weight_gram'] ?>"
            data-stock="<?= (int) $v['qty_available'] ?>"
            data-batch="<?= Security::e($v['fefo_batch_code'] ?? 'Đang cập nhật') ?>"
            data-exp="<?= Security::e($v['fefo_exp_date'] ?? 'Đang cập nhật') ?>"
            data-source="<?= Security::e($v['fefo_harvest_source'] ?? $product['origin_region']) ?>">
            <?= Security::e($v['variant_name']) ?>
          </button>
        <?php endforeach; ?>
      </div>

      <div class="fefo-box">
        <div><strong>Tồn kho FEFO hiện tại:</strong> <span id="js-stock"><?= (int) $first['qty_available'] ?></span> sản phẩm · Khối lượng: <span id="js-weight"><?= (int) $first['weight_gram'] ?></span>g</div>
        <div style="margin-top:4px;"><strong>Lô xuất ưu tiên (QR):</strong> <code id="js-batch"><?= Security::e($first['fefo_batch_code'] ?? 'N/A') ?></code> · HSD: <strong id="js-exp"><?= Security::e($first['fefo_exp_date'] ?? 'N/A') ?></strong></div>
        <div style="margin-top:4px;"><strong>Nguồn thu hoạch:</strong> <span id="js-source"><?= Security::e($first['fefo_harvest_source'] ?? $product['origin_region']) ?></span></div>
      </div>

      <div class="buy-row">
        <input type="number" id="js-qty" class="qty-input" value="1" min="1" max="<?= max(1, (int) $first['qty_available']) ?>" aria-label="Số lượng">
        <button type="button" class="btn-primary" id="js-add-cart" style="flex:1;">
          Thêm vào giỏ hàng
        </button>
      </div>
      <p id="js-cart-msg" style="margin:10px 0 0; font-size:13px; color:#1E4D2B; font-weight:600; display:none;"></p>
    <?php endif; ?>
  </div>
</section>

<?php if (!empty($product['related'])): ?>
<section style="margin-top:48px;">
  <div class="section-head">
    <h2 class="section-title" style="font-size:24px;">Sản Phẩm Cùng Danh Mục</h2>
  </div>
  <div class="product-grid">
    <?php foreach ($product['related'] as $rel): ?>
      <article class="product-card">
        <a href="/san-pham/<?= Security::e($rel['slug']) ?>" class="product-thumb">
          <img src="<?= Security::e($rel['image_url']) ?>" alt="<?= Security::e($rel['name']) ?>" loading="lazy">
        </a>
        <div class="product-body">
          <div class="product-meta"><?= Security::e($rel['origin_region']) ?></div>
          <h3 class="product-title"><a href="/san-pham/<?= Security::e($rel['slug']) ?>"><?= Security::e($rel['name']) ?></a></h3>
          <div class="product-footer">
            <span class="product-price">Từ <?= CatalogService::formatVnd((int) $rel['min_price_vnd']) ?></span>
          </div>
        </div>
      </article>
    <?php endforeach; ?>
  </div>
</section>
<?php endif; ?>

<script>
(function () {
  const buttons = document.querySelectorAll('#js-variant-list .variant-btn');
  const priceEl = document.getElementById('js-price');
  const skuEl = document.getElementById('js-sku');
  const stockEl = document.getElementById('js-stock');
  const weightEl = document.getElementById('js-weight');
  const batchEl = document.getElementById('js-batch');
  const expEl = document.getElementById('js-exp');
  const sourceEl = document.getElementById('js-source');
  const qtyInput = document.getElementById('js-qty');
  const addBtn = document.getElementById('js-add-cart');
  const msgEl = document.getElementById('js-cart-msg');
  const navCount = document.getElementById('nav-cart-count');

  const fmtVnd = (n) => new Intl.NumberFormat('vi-VN').format(n) + '₫';

  buttons.forEach((btn) => {
    btn.addEventListener('click', () => {
      buttons.forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
      const stock = parseInt(btn.dataset.stock || '0', 10);
      priceEl.textContent = fmtVnd(parseInt(btn.dataset.price || '0', 10));
      skuEl.textContent = btn.dataset.sku || '';
      stockEl.textContent = String(stock);
      weightEl.textContent = btn.dataset.weight || '';
      batchEl.textContent = btn.dataset.batch || 'N/A';
      expEl.textContent = btn.dataset.exp || 'N/A';
      sourceEl.textContent = btn.dataset.source || '';
      qtyInput.max = String(Math.max(1, stock));
      if (parseInt(qtyInput.value, 10) > stock) qtyInput.value = String(Math.max(1, stock));
      addBtn.disabled = stock <= 0;
      addBtn.textContent = stock > 0 ? 'Thêm vào giỏ hàng' : 'Tạm hết hàng';
    });
  });

  if (addBtn) {
    addBtn.addEventListener('click', () => {
      const active = document.querySelector('#js-variant-list .variant-btn.active');
      const qty = Math.max(1, parseInt(qtyInput.value || '1', 10));
      const current = parseInt(navCount.textContent || '0', 10);
      navCount.textContent = String(current + qty);
      msgEl.style.display = 'block';
      msgEl.textContent = 'Đã chọn ' + qty + ' × ' + (active?.textContent.trim() || '') + ' (SKU: ' + (active?.dataset.sku || '') + '). Bước tiếp theo sẽ nối thẳng vào module Giỏ hàng & Đặt hàng FEFO!';
    });
  }
})();
</script>
