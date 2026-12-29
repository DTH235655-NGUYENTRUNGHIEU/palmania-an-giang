<?php
declare(strict_types=1);

namespace App\Core;

final class Response
{
    public static function json(array $data, int $status = 200): void
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
    }

    public static function view(string $viewName, array $data = []): void
    {
        extract($data, EXTR_SKIP);
        $viewPath = dirname(__DIR__, 2) . '/views/' . ltrim($viewName, '/') . '.php';
        if (!is_file($viewPath)) {
            http_response_code(500);
            echo 'View not found: ' . Security::e($viewName);
            return;
        }
        require $viewPath;
    }

    public static function render(string $viewName, array $data = [], string $layout = 'layouts/main', int $status = 200): void
    {
        http_response_code($status);
        $viewPath = dirname(__DIR__, 2) . '/views/' . ltrim($viewName, '/') . '.php';
        $layoutPath = dirname(__DIR__, 2) . '/views/' . ltrim($layout, '/') . '.php';

        if (!is_file($viewPath) || !is_file($layoutPath)) {
            http_response_code(500);
            echo 'Template not found.';
            return;
        }

        extract($data, EXTR_SKIP);
        ob_start();
        require $viewPath;
        $content = (string) ob_get_clean();

        require $layoutPath;
    }

    public static function notFound(string $message = 'Trang bạn tìm không tồn tại hoặc sản phẩm đã ngừng kinh doanh.'): void
    {
        self::render('pages/404', [
            'pageTitle' => 'Không tìm thấy trang — Palmania An Giang',
            'message'   => $message,
        ], 'layouts/main', 404);
    }
}
