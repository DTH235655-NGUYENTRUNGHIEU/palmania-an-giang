<?php
declare(strict_types=1);

namespace App\Core;

final class Security
{
    public static function e(?string $value): string
    {
        return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    /**
     * Băm SĐT bằng HMAC-SHA256 kèm Pepper bí mật từ .env (chống dò Rainbow Table theo NĐ 13).
     */
    public static function phoneHash(string $phone): string
    {
        $normalized = preg_replace('/\D+/', '', $phone) ?? '';
        $pepper = Env::get('PHONE_HMAC_KEY', 'dev-fallback-pepper-change-in-env');
        return hash_hmac('sha256', $normalized, $pepper);
    }

    public static function csrfToken(): string
    {
        if (session_status() !== PHP_SESSION_ACTIVE) {
            session_start();
        }
        if (empty($_SESSION['_csrf_token'])) {
            $_SESSION['_csrf_token'] = bin2hex(random_bytes(32));
        }
        return $_SESSION['_csrf_token'];
    }
}
