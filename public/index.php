<?php
declare(strict_types=1);

use App\Core\Autoloader;
use App\Core\Database;
use App\Core\Env;
use App\Core\Response;
use App\Core\Router;
use App\Modules\Catalog\CatalogService;

define('ROOT_DIR', dirname(__DIR__));

if (is_file(ROOT_DIR . '/vendor/autoload.php')) {
    require_once ROOT_DIR . '/vendor/autoload.php';
} else {
    require_once ROOT_DIR . '/src/Core/Autoloader.php';
    Autoloader::register(ROOT_DIR . '/src');
}

Env::load(ROOT_DIR . '/.env');
$appCfg = require ROOT_DIR . '/config/app.php';
date_default_timezone_set($appCfg['timezone']);

$router = new Router();

// Trang chủ kiểm tra kết nối DB và danh sách sản phẩm Palmania
$router->get('/', static function () use ($appCfg): void {
    $dbStatus = 'OK';
    $products = [];
    try {
        $products = (new CatalogService())->getFeaturedCatalog();
    } catch (Throwable $e) {
        $dbStatus = $appCfg['debug'] ? $e->getMessage() : 'Database connection error';
    }
    Response::view('pages/home', [
        'appName'  => $appCfg['name'],
        'dbStatus' => $dbStatus,
        'products' => $products,
    ]);
});

// Endpoint kiểm tra sức khỏe hệ thống & đếm đủ 19 bảng MySQL
$router->get('/health', static function (): void {
    try {
        $pdo = Database::connection();
        $stmt = $pdo->query("SELECT COUNT(*) AS cnt FROM information_schema.tables WHERE table_schema = DATABASE()");
        $tables = (int) ($stmt->fetch()['cnt'] ?? 0);
        Response::json([
            'status'      => 'healthy',
            'php_version' => PHP_VERSION,
            'db_tables'   => $tables,
            'expected'    => 19,
        ]);
    } catch (Throwable $e) {
        Response::json(['status' => 'unhealthy', 'error' => $e->getMessage()], 500);
    }
});

// Tự động nạp route từ các module đang bật trong config/features.php
$features = require ROOT_DIR . '/config/features.php';
$moduleMap = [
    'catalog'   => 'Catalog',
    'inventory' => 'Inventory',
    'cart'      => 'Cart',
    'order'     => 'Order',
    'payment'   => 'Payment',
    'voucher'   => 'Voucher',
    'auth'      => 'Auth',
    'blog'      => 'Blog',
];

foreach ($moduleMap as $flag => $dirName) {
    if (!empty($features[$flag])) {
        $routeFile = ROOT_DIR . "/src/Modules/{$dirName}/routes.php";
        if (is_file($routeFile)) {
            $register = require $routeFile;
            if (is_callable($register)) {
                $register($router);
            }
        }
    }
}

$router->dispatch($_SERVER['REQUEST_METHOD'] ?? 'GET', $_SERVER['REQUEST_URI'] ?? '/');
