<?php

declare(strict_types=1);

/*
 * MySQL baglantı ayarları.
 * Shared hosting / farklı makinelerde ortam değişkenleriyle ezilebilir.
 */
function dbConfig(): array {
    return [
        'host' => getenv('DB_HOST') ?: '127.0.0.1',
        'port' => (int)(getenv('DB_PORT') ?: 3306),
        'name' => getenv('DB_NAME') ?: 'vizite66',
        'user' => getenv('DB_USER') ?: 'vizite',
        'pass' => getenv('DB_PASS') !== false ? getenv('DB_PASS') : 'Vizite2026!',
        'charset' => 'utf8mb4',
    ];
}

function dbDsn(bool $withDatabase = true): string {
    $c = dbConfig();
    $dsn = 'mysql:host=' . $c['host'] . ';port=' . $c['port'] . ';charset=' . $c['charset'];
    if ($withDatabase) {
        $dsn .= ';dbname=' . $c['name'];
    }
    return $dsn;
}
