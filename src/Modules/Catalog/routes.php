<?php
declare(strict_types=1);

use App\Core\Router;
use App\Modules\Catalog\CatalogController;

return static function (Router $router): void {
    $controller = new CatalogController();
    $router->get('/api/products', [$controller, 'indexApi']);
};
