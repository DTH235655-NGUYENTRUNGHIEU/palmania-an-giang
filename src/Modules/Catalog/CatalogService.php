<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

final class CatalogService
{
    public function __construct(private readonly CatalogRepository $repo = new CatalogRepository())
    {
    }

    public function getFeaturedCatalog(): array
    {
        return $this->repo->listActiveProducts(10);
    }
}
