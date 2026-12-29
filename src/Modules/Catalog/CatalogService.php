<?php
declare(strict_types=1);

namespace App\Modules\Catalog;

final class CatalogService
{
    public function __construct(private readonly CatalogRepository $repo = new CatalogRepository())
    {
    }

    public function getHomeData(?string $categorySlug = null, ?string $keyword = null): array
    {
        $categories = $this->repo->listCategories();
        $products = $this->repo->listActiveProducts($categorySlug, $keyword, 20);
        foreach ($products as &$p) {
            $p['image_url'] = self::resolveProductImage((int) $p['id']);
        }
        unset($p);

        return [
            'categories'     => $categories,
            'products'       => $products,
            'posts'          => $this->repo->listPublishedPosts(3),
            'activeCategory' => $categorySlug ?? '',
            'keyword'        => $keyword ?? '',
        ];
    }

    public function getFeaturedCatalog(): array
    {
        $products = $this->repo->listActiveProducts(null, null, 10);
        foreach ($products as &$p) {
            $p['image_url'] = self::resolveProductImage((int) $p['id']);
        }
        unset($p);
        return $products;
    }

    public function getProductDetail(string $slug): ?array
    {
        $product = $this->repo->findProductBySlug($slug);
        if ($product === null) {
            return null;
        }

        $product['image_url'] = self::resolveProductImage((int) $product['id']);
        foreach ($product['related'] as &$rel) {
            $rel['image_url'] = self::resolveProductImage((int) $rel['id']);
        }
        unset($rel);

        return $product;
    }

    public static function resolveProductImage(int $productId): string
    {
        return match ($productId) {
            1, 3, 4 => '/assets/images/sugar-jars.jpg',
            2       => '/assets/images/nectar-bottle.jpg',
            5, 6    => '/assets/images/dried-palmyra.jpg',
            7, 8    => '/assets/images/cake-tea.jpg',
            9, 10   => '/assets/images/ocop-giftbox.jpg',
            default => '/assets/images/sugar-jars.jpg',
        };
    }

    public static function formatVnd(int $amount): string
    {
        return number_format($amount, 0, ',', '.') . '₫';
    }
}
