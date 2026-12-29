<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

use App\Core\Database;
use PDO;

final class CatalogRepository
{
    public function listCategories(): array
    {
        $sql = "
            SELECT c.id, c.slug, c.name, c.description,
                   COUNT(DISTINCT p.id) AS product_count
            FROM categories c
            LEFT JOIN products p
              ON p.category_id = c.id AND p.is_active = 1 AND p.deleted_at IS NULL
            WHERE c.is_active = 1 AND c.deleted_at IS NULL
            GROUP BY c.id, c.slug, c.name, c.description, c.sort_order
            ORDER BY c.sort_order ASC, c.id ASC
        ";
        return Database::connection()->query($sql)->fetchAll();
    }

    public function listActiveProducts(?string $categorySlug = null, ?string $keyword = null, int $limit = 20): array
    {
        $where = ['p.is_active = 1', 'p.deleted_at IS NULL'];
        $params = [];

        if ($categorySlug !== null && $categorySlug !== '') {
            $where[] = 'c.slug = :cat_slug';
            $params[':cat_slug'] = $categorySlug;
        }

        if ($keyword !== null && $keyword !== '') {
            $where[] = '(p.name LIKE :kw1 OR p.short_desc LIKE :kw2 OR p.origin_region LIKE :kw3)';
            $like = '%' . $keyword . '%';
            $params[':kw1'] = $like;
            $params[':kw2'] = $like;
            $params[':kw3'] = $like;
        }

        $sql = "
            SELECT p.id, p.category_id, p.slug, p.name, p.badge, p.ocop_star,
                   p.origin_region, p.gi_index_note, p.short_desc,
                   c.name AS category_name, c.slug AS category_slug,
                   MIN(v.price_vnd) AS min_price_vnd,
                   MAX(v.price_vnd) AS max_price_vnd,
                   COUNT(DISTINCT v.id) AS variant_count,
                   COALESCE(SUM(inv.stock_qty), 0) AS total_stock
            FROM products p
            INNER JOIN categories c ON c.id = p.category_id
            INNER JOIN product_variants v
              ON v.product_id = p.id AND v.is_active = 1 AND v.deleted_at IS NULL
            LEFT JOIN (
                SELECT variant_id, SUM(qty_available) AS stock_qty
                FROM inventory_batches
                WHERE qty_available > 0 AND exp_date > CURDATE()
                GROUP BY variant_id
            ) inv ON inv.variant_id = v.id
            WHERE " . implode(' AND ', $where) . "
            GROUP BY p.id, p.category_id, p.slug, p.name, p.badge, p.ocop_star,
                     p.origin_region, p.gi_index_note, p.short_desc, c.name, c.slug
            ORDER BY p.id ASC
            LIMIT :lim
        ";

        $stmt = Database::connection()->prepare($sql);
        foreach ($params as $k => $val) {
            $stmt->bindValue($k, $val, PDO::PARAM_STR);
        }
        $stmt->bindValue(':lim', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function findProductBySlug(string $slug): ?array
    {
        $sql = "
            SELECT p.*, c.name AS category_name, c.slug AS category_slug
            FROM products p
            INNER JOIN categories c ON c.id = p.category_id
            WHERE p.slug = :slug AND p.is_active = 1 AND p.deleted_at IS NULL
            LIMIT 1
        ";
        $stmt = Database::connection()->prepare($sql);
        $stmt->execute([':slug' => $slug]);
        $product = $stmt->fetch();
        if (!$product) {
            return null;
        }

        // Lấy toàn bộ biến thể kèm tổng tồn kho FEFO và lô sắp hết hạn gần nhất
        $vSql = "
            SELECT v.id, v.sku, v.variant_name, v.price_vnd, v.compare_at_price_vnd, v.weight_gram,
                   COALESCE((
                       SELECT SUM(b.qty_available)
                       FROM inventory_batches b
                       WHERE b.variant_id = v.id AND b.qty_available > 0 AND b.exp_date > CURDATE()
                   ), 0) AS qty_available,
                   (
                       SELECT b.batch_code
                       FROM inventory_batches b
                       WHERE b.variant_id = v.id AND b.qty_available > 0 AND b.exp_date > CURDATE()
                       ORDER BY b.exp_date ASC, b.id ASC
                       LIMIT 1
                   ) AS fefo_batch_code,
                   (
                       SELECT b.exp_date
                       FROM inventory_batches b
                       WHERE b.variant_id = v.id AND b.qty_available > 0 AND b.exp_date > CURDATE()
                       ORDER BY b.exp_date ASC, b.id ASC
                       LIMIT 1
                   ) AS fefo_exp_date,
                   (
                       SELECT b.harvest_source
                       FROM inventory_batches b
                       WHERE b.variant_id = v.id AND b.qty_available > 0 AND b.exp_date > CURDATE()
                       ORDER BY b.exp_date ASC, b.id ASC
                       LIMIT 1
                   ) AS fefo_harvest_source
            FROM product_variants v
            WHERE v.product_id = :pid AND v.is_active = 1 AND v.deleted_at IS NULL
            ORDER BY v.price_vnd ASC, v.id ASC
        ";
        $vStmt = Database::connection()->prepare($vSql);
        $vStmt->execute([':pid' => (int) $product['id']]);
        $product['variants'] = $vStmt->fetchAll();

        // Sản phẩm liên quan cùng danh mục
        $rSql = "
            SELECT p.id, p.slug, p.name, p.badge, p.origin_region,
                   MIN(v.price_vnd) AS min_price_vnd,
                   COUNT(DISTINCT v.id) AS variant_count
            FROM products p
            INNER JOIN product_variants v
              ON v.product_id = p.id AND v.is_active = 1 AND v.deleted_at IS NULL
            WHERE p.category_id = :cid AND p.id <> :pid AND p.is_active = 1 AND p.deleted_at IS NULL
            GROUP BY p.id, p.slug, p.name, p.badge, p.origin_region
            ORDER BY p.id ASC
            LIMIT 3
        ";
        $rStmt = Database::connection()->prepare($rSql);
        $rStmt->execute([':cid' => (int) $product['category_id'], ':pid' => (int) $product['id']]);
        $product['related'] = $rStmt->fetchAll();

        return $product;
    }

    public function listPublishedPosts(int $limit = 3): array
    {
        $sql = "
            SELECT id, slug, title, meta_description, published_at
            FROM posts
            WHERE status = 'published'
            ORDER BY published_at DESC, id DESC
            LIMIT :lim
        ";
        $stmt = Database::connection()->prepare($sql);
        $stmt->bindValue(':lim', $limit, PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }
}
