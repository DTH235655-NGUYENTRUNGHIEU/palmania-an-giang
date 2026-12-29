<?php
declare(strict_types=1);

namespace App\Modules\Inventory;

use PDO;

final class InventoryRepository
{
    /**
     * Khóa dòng FEFO (ưu tiên lô sắp hết hạn trước) bên trong Transaction đang mở.
     */
    public function lockFefoBatchForUpdate(PDO $pdo, int $variantId, int $qtyNeeded): ?array
    {
        $sql = "
            SELECT id, batch_code, exp_date, qty_available
            FROM inventory_batches
            WHERE variant_id = :variant_id
              AND qty_available >= :qty
              AND exp_date > CURDATE()
            ORDER BY exp_date ASC, id ASC
            LIMIT 1
            FOR UPDATE
        ";
        $stmt = $pdo->prepare($sql);
        $stmt->execute([':variant_id' => $variantId, ':qty' => $qtyNeeded]);
        $row = $stmt->fetch();
        return $row ?: null;
    }
}
