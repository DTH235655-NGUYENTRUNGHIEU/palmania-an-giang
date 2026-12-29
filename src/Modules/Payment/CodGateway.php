<?php
declare(strict_types=1);

namespace App\Modules\Payment;

final class CodGateway implements PaymentGatewayInterface
{
    public function providerName(): string
    {
        return 'COD';
    }

    public function createPayment(array $order): array
    {
        return ['payment_url' => null, 'status' => 'UNPAID'];
    }

    public function verifyWebhookSignature(array $payload): bool
    {
        return true;
    }
}
