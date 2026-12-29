<?php
declare(strict_types=1);

namespace App\Core;

final class Router
{
    /** @var array<string, list<array{pattern: string, regex: string, handler: callable}>> */
    private array $routes = ['GET' => [], 'POST' => []];

    public function get(string $path, callable $handler): void
    {
        $this->addRoute('GET', $path, $handler);
    }

    public function post(string $path, callable $handler): void
    {
        $this->addRoute('POST', $path, $handler);
    }

    private function addRoute(string $method, string $path, callable $handler): void
    {
        $normalized = $this->normalize($path);
        $regex = preg_replace('/\{([a-zA-Z_][a-zA-Z0-9_]*)\}/', '(?P<$1>[^/]+)', $normalized);
        $this->routes[$method][] = [
            'pattern' => $normalized,
            'regex'   => '#^' . $regex . '$#',
            'handler' => $handler,
        ];
    }

    public function dispatch(string $method, string $uri): void
    {
        $httpMethod = strtoupper($method);
        $path = $this->normalize(parse_url($uri, PHP_URL_PATH) ?: '/');

        foreach ($this->routes[$httpMethod] ?? [] as $route) {
            if (preg_match($route['regex'], $path, $matches)) {
                $params = array_filter($matches, static fn ($k) => !is_int($k), ARRAY_FILTER_USE_KEY);
                $handler = $route['handler'];
                $ref = is_array($handler)
                    ? new \ReflectionMethod($handler[0], $handler[1])
                    : new \ReflectionFunction($handler);
                if ($ref->getNumberOfParameters() > 0) {
                    $handler($params);
                } else {
                    $handler();
                }
                return;
            }
        }

        if (str_starts_with($path, '/api/')) {
            Response::json(['status' => 'error', 'message' => 'API endpoint not found', 'path' => $path], 404);
            return;
        }

        Response::notFound();
    }

    private function normalize(string $path): string
    {
        $trimmed = '/' . trim($path, '/');
        return $trimmed === '' ? '/' : $trimmed;
    }
}
