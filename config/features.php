<?php
declare(strict_types=1);

/**
 * Feature Flags: Bật/tắt từng module độc lập mà không cần sửa code lõi.
 * Đổi true -> false để vô hiệu hóa route của module đó ngay lập tức.
 */
return [
    'catalog'   => true,
    'inventory' => true,
    'cart'      => true,
    'order'     => true,
    'payment'   => true,
    'voucher'   => true,
    'auth'      => true,
    'blog'      => true,
];
