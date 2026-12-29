<?php
declare(strict_types=1);

use App\Core\Router;
use App\Modules\Catalog\CatalogController;

return static function (Router $router): void {
    $controller = new CatalogController();
    $router->get('/', [$controller, 'homePage']);
    $router->get('/san-pham/{slug}', [$controller, 'productDetailPage']);
    $router->get('/api/products', [$controller, 'indexApi']);
    $router->get('/api/products/{slug}', [$controller, 'detailApi']);
};
