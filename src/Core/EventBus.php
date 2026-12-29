<?php
declare(strict_types=1);

namespace App\Core;

/**
 * Pub/Sub nội bộ giúp tách rời hoàn toàn các module (VD: Order phát 'order.created',
 * Notification/Analytics tự đăng ký nghe; xóa module phụ không làm lỗi đặt hàng).
 */
final class EventBus
{
    /** @var array<string, list<callable>> */
    private static array $listeners = [];

    public static function listen(string $event, callable $listener): void
    {
        self::$listeners[$event][] = $listener;
    }

    public static function dispatch(string $event, array $payload = []): void
    {
        foreach (self::$listeners[$event] ?? [] as $listener) {
            $listener($payload);
        }
    }
}
