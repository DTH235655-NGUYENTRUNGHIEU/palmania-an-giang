<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

use App\Core\Database;

final class CatalogRepository
{
    public function listActiveProducts(int $limit = 12): array
    {
        $sql = "
            SELECT p.id, p.slug, p.name, p.badge, p.origin_region, p.short_desc,
                   MIN(v.price_vnd) AS min_price_vnd,
                   COUNT(v.id) AS variant_count
            FROM products p
            INNER JOIN product_variants v ON v.product_id = p.id AND v.is_active = 1 AND v.deleted_at IS NULL
            WHERE p.is_active = 1 AND p.deleted_at IS NULL
            GROUP BY p.id
            ORDER BY p.id ASC
            LIMIT :lim
        ";
        $stmt = Database::connection()->prepare($sql);
        $stmt->bindValue(':lim', $limit, \PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }
}
