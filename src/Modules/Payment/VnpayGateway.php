<?php
declare(strict_types=1);

namespace App\Modules\Payment;

final class VnpayGateway implements PaymentGatewayInterface
{
    public function providerName(): string
    {
        return 'VNPAY';
    }

    public function createPayment(array $order): array
    {
        // TODO: Tạo URL thanh toán VNPay Sandbox ký HMAC-SHA512 từ .env
        return ['payment_url' => null, 'status' => 'PENDING_PAYMENT'];
    }

    public function verifyWebhookSignature(array $payload): bool
    {
        // TODO: Xác thực vnp_SecureHash bằng hash_equals() trước khi cập nhật đơn
        return false;
    }
}
