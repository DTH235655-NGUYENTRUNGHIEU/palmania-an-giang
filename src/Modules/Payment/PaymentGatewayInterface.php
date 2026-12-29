<?php
declare(strict_types=1);

namespace App\Modules\Payment;

interface PaymentGatewayInterface
{
    public function providerName(): string;

    /** @return array{payment_url: ?string, status: string} */
    public function createPayment(array $order): array;

    public function verifyWebhookSignature(array $payload): bool;
}
