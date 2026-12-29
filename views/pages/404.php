<?php
declare(strict_types=1);
use App\Core\Security;
?>
<section style="text-align:center; padding:80px 20px;">
  <h1 style="font-family:'Playfair Display',serif; font-size:48px; color:#1E4D2B; margin:0 0 12px;">404</h1>
  <p style="font-size:16px; color:#526658; margin:0 0 24px;"><?= Security::e($message ?? 'Không tìm thấy trang.') ?></p>
  <a href="/" class="btn-primary">Quay về trang chủ Palmania</a>
</section>
