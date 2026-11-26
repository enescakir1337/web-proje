<?php

declare(strict_types=1);

/*
 * 66 Vizite MySQL kurulum betiği.
 * Kullanım: php backend/database/kurulum.php
 *
 * Veritabanını, uygulama kullanıcısını, şemayı, saklı yordamları,
 * tetikleyicileri ve örnek verileri oluşturur / günceller.
 */

require_once __DIR__ . '/config.php';

function splitSqlFile(string $path): array {
    if (!is_file($path)) {
        return [];
    }
    $chunks = explode('-- @@SPLIT@@', (string)file_get_contents($path));
    $statements = [];
    foreach ($chunks as $chunk) {
        $chunk = trim($chunk);
        if ($chunk === '') {
            continue;
        }
        $statements[] = $chunk;
    }
    return $statements;
}

function adminConnection(): PDO {
    $cfg = dbConfig();
    $dsn = 'mysql:host=' . $cfg['host'] . ';port=' . $cfg['port'] . ';charset=' . $cfg['charset'];
    $rootPass = getenv('DB_ROOT_PASS');
    $attempts = [
        ['root', ''],
        ['root', $rootPass === false ? '' : $rootPass],
        ['root', 'Vizite2026!'],
    ];
    $lastError = null;
    foreach ($attempts as [$user, $pass]) {
        if ($user === 'root' && $pass === '' && $rootPass !== false && $rootPass !== '') {
            continue;
        }
        try {
            return new PDO($dsn, $user, $pass, [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            ]);
        } catch (PDOException $e) {
            $lastError = $e;
        }
    }
    throw new RuntimeException(
        'MySQL yönetici bağlantısı kurulamadı. DB_ROOT_PASS ortam değişkenini ayarlayın. (' . $lastError->getMessage() . ')'
    );
}

$cfg = dbConfig();

echo "[1/5] MySQL yönetici bağlantısı...\n";
$admin = adminConnection();

// Binary log açıkken saklı yordam/tetikleyici oluşturma izni için gereklidir.
try {
    $admin->exec('SET GLOBAL log_bin_trust_function_creators = 1');
} catch (PDOException $e) {
    echo "Not: log_bin_trust_function_creators ayarlanamadı (" . $e->getMessage() . ")\n";
}

echo "[2/5] Veritabanı ve uygulama kullanıcısı...\n";
$admin->exec('CREATE DATABASE IF NOT EXISTS `' . $cfg['name'] . '` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci');
foreach (['localhost', '127.0.0.1'] as $host) {
    $admin->exec("CREATE USER IF NOT EXISTS '" . $cfg['user'] . "'@'" . $host . "' IDENTIFIED BY '" . $cfg['pass'] . "'");
    $admin->exec("GRANT ALL PRIVILEGES ON `" . $cfg['name'] . "`.* TO '" . $cfg['user'] . "'@'" . $host . "'");
}
$admin->exec('FLUSH PRIVILEGES');

echo "[3/5] Uygulama bağlantısı...\n";
$pdo = new PDO(dbDsn(), $cfg['user'], $cfg['pass'], [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
]);
$pdo->exec('SET SESSION sql_mode = \'NO_AUTO_VALUE_ON_ZERO\'');
$pdo->exec("SET time_zone = '+00:00'");

echo "[4/5] Şema, saklı yordamlar ve tetikleyiciler...\n";
$schemaStatements = splitSqlFile(__DIR__ . '/schema.sql');
foreach ($schemaStatements as $i => $sql) {
    try {
        $pdo->exec($sql);
    } catch (PDOException $e) {
        $mysqlCode = (int)($e->errorInfo[1] ?? 0);
        // 1061: yinelenen indeks, 1060: yinelenen kolon, 1050: var olan tablo
        if (in_array($mysqlCode, [1050, 1060, 1061], true)) {
            continue;
        }
        throw new RuntimeException('schema.sql ifadesi ' . ($i + 1) . ' başarısız: ' . $e->getMessage());
    }
}

echo "[5/5] Örnek veriler...\n";
$seedStatements = splitSqlFile(__DIR__ . '/veritabani_kurulum.sql');
foreach ($seedStatements as $i => $sql) {
    try {
        $pdo->exec($sql);
    } catch (PDOException $e) {
        throw new RuntimeException('veritabani_kurulum.sql ifadesi ' . ($i + 1) . ' başarısız: ' . $e->getMessage());
    }
}

echo "\nKurulum tamamlandı: " . $cfg['name'] . " (MySQL)\n";
