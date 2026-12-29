<?php
declare(strict_types=1);

use App\Core\Env;

return [
    'name'     => Env::get('APP_NAME', 'Palmania An Giang'),
    'env'      => Env::get('APP_ENV', 'local'),
    'debug'    => Env::get('APP_DEBUG', 'true') === 'true',
    'url'      => Env::get('APP_URL', 'http://palmania.local'),
    'timezone' => 'Asia/Ho_Chi_Minh',
];
