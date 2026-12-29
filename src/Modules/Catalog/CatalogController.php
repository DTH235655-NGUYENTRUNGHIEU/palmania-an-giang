<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

use App\Core\Response;

final class CatalogController
{
    public function __construct(private readonly CatalogService $service = new CatalogService())
    {
    }

    public function homePage(): void
    {
        $cat = isset($_GET['cat']) ? trim((string) $_GET['cat']) : null;
        $kw = isset($_GET['q']) ? trim((string) $_GET['q']) : null;

        $data = $this->service->getHomeData($cat, $kw);
        $data['pageTitle'] = 'Palmania An Giang — Tinh Hoa Từ Cây Thốt Nốt';
        $data['metaDesc'] = 'Đặc sản đường thốt nốt hữu cơ, mật hoa thốt nốt nguyên chất OCOP 4 sao vùng Bảy Núi An Giang. Xuất kho FEFO chuẩn tươi mới, truy xuất nguồn gốc QR.';

        Response::render('pages/home', $data);
    }

    public function productDetailPage(array $params): void
    {
        $slug = trim((string) ($params['slug'] ?? ''));
        $product = $this->service->getProductDetail($slug);

        if ($product === null) {
            Response::notFound('Không tìm thấy sản phẩm bạn yêu cầu.');
            return;
        }

        Response::render('pages/product_detail', [
            'pageTitle' => $product['name'] . ' — Palmania An Giang',
            'metaDesc'  => $product['short_desc'],
            'product'   => $product,
        ]);
    }

    public function indexApi(): void
    {
        Response::json([
            'status' => 'ok',
            'items'  => $this->service->getFeaturedCatalog(),
        ]);
    }

    public function detailApi(array $params): void
    {
        $slug = trim((string) ($params['slug'] ?? ''));
        $product = $this->service->getProductDetail($slug);
        if ($product === null) {
            Response::json(['status' => 'error', 'message' => 'Product not found'], 404);
            return;
        }
        Response::json(['status' => 'ok', 'product' => $product]);
    }
}
