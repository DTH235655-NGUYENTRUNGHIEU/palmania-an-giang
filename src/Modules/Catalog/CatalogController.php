<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

use App\Core\Response;

final class CatalogController
{
    public function indexApi(): void
    {
        $service = new CatalogService();
        Response::json([
            'status' => 'ok',
            'items'  => $service->getFeaturedCatalog(),
        ]);
    }
}
