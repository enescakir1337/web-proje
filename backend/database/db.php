<?php

declare(strict_types=1);

require_once __DIR__ . '/config.php';

function getDbConnection(): PDO {
    static $pdo = null;

    if ($pdo === null) {
        $cfg = dbConfig();
        $pdo = new PDO(dbDsn(), $cfg['user'], $cfg['pass'], [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
        // CURRENT_TIMESTAMP varsayılanları ile UTC_TIMESTAMP() tetikleyicileri aynı saat diliminde olsun.
        $pdo->exec("SET time_zone = '+00:00'");
    }

    return $pdo;
}

/*
 * Uygulama katmanındaki tüm veri işlemleri saklı yordam çağrısıyla yapılır.
 * Ham veri sorgusu bulunmaz; tüm işlemler saklı yordamlar üzerinden yürür.
 */
function callProcRows(string $call, array $params = []): array {
    $stmt = getDbConnection()->prepare($call);
    $stmt->execute($params);
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    $stmt->closeCursor();
    return $rows;
}

function callProcRow(string $call, array $params = []): ?array {
    $rows = callProcRows($call, $params);
    return $rows[0] ?? null;
}

function callProcCell(string $call, array $params = []) {
    $row = callProcRow($call, $params);
    return $row === null ? null : reset($row);
}

function registerUser(string $fullName, string $email, string $password, string $planTier = 'free', string $phoneNumber = '', string $occupation = ''): array {
    $email = strtolower(trim($email));
    $fullName = trim($fullName);
    $phoneNumber = trim($phoneNumber);
    $occupation = trim($occupation);
    $role = 'user';

    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        throw new InvalidArgumentException('Geçerli bir e-posta adresi giriniz.');
    }

    if (!in_array($planTier, ['free', 'pro', 'business'], true)) {
        $planTier = 'free';
    }

    $result = callProcRow(
        'CALL sp_user_register(?, ?, ?, ?, ?, ?, ?, ?)',
        [
            $fullName,
            $email,
            password_hash($password, PASSWORD_BCRYPT),
            bin2hex(random_bytes(16)),
            $phoneNumber === '' ? null : $phoneNumber,
            $occupation === '' ? null : $occupation,
            $role,
            $planTier,
        ]
    );

    if (($result['status'] ?? '') === 'DUPLICATE') {
        throw new InvalidArgumentException('Bu e-posta adresi ile kayıtlı bir hesap zaten var.');
    }

    return [
        'id' => (int)($result['user_id'] ?? 0),
        'fullName' => $fullName,
        'email' => $email,
        'planTier' => $planTier,
        'role' => $role,
        'phoneNumber' => $phoneNumber === '' ? null : $phoneNumber,
        'occupation' => $occupation === '' ? null : $occupation,
    ];
}

function authenticateUser(string $email, string $password): array {
    $user = callProcRow('CALL sp_user_authenticate(?)', [strtolower(trim($email))]);

    if ($user === null) {
        throw new InvalidArgumentException('E-posta adresi veya şifre hatalı.');
    }

    $isPasswordValid = password_verify($password, (string)$user['password_hash']);

    if (!$isPasswordValid && !empty($user['salt'])) {
        $pbkdf2Hash = hash_pbkdf2('sha512', $password, (string)$user['salt'], 100000, 128);
        $isPasswordValid = hash_equals((string)$user['password_hash'], $pbkdf2Hash);
    }

    if (!$isPasswordValid) {
        throw new InvalidArgumentException('E-posta adresi veya şifre hatalı.');
    }

    return [
        'id' => (int)$user['id'],
        'fullName' => $user['full_name'],
        'email' => $user['email'],
        'planTier' => $user['plan_tier'] ?? 'free',
        'role' => $user['role'] ?? 'user',
        'createdAt' => $user['created_at'] ?? null,
    ];
}

function getAllUsers(): array {
    return callProcRows('CALL sp_user_get_all()');
}

function getUserById(int $userId): ?array {
    return callProcRow('CALL sp_user_get_by_id(?)', [$userId]);
}

function findUserIdByEmail(string $email): ?int {
    $row = callProcRow('CALL sp_user_id_by_email(?)', [strtolower(trim($email))]);
    return $row === null ? null : (int)$row['id'];
}

function createVehicle(int $userId, string $plateNumber, string $brandModel = '', string $color = '', string $ownerName = '', string $contactPhone = ''): array {
    $plateNumber = trim($plateNumber);
    $brandModel = trim($brandModel);
    $color = trim($color);
    $ownerName = trim($ownerName);
    $contactPhone = trim($contactPhone);

    $result = callProcRow(
        'CALL sp_vehicle_create(?, ?, ?, ?, ?, ?)',
        [
            $userId,
            $plateNumber,
            $brandModel,
            $color,
            $ownerName === '' ? null : $ownerName,
            $contactPhone === '' ? null : $contactPhone,
        ]
    );

    return [
        'id' => (int)($result['id'] ?? 0),
        'userId' => $userId,
        'plateNumber' => $plateNumber,
        'brandModel' => $brandModel,
        'color' => $color,
        'ownerName' => $ownerName === '' ? null : $ownerName,
        'contactPhone' => $contactPhone === '' ? null : $contactPhone,
    ];
}

function getVehiclesByUserId(int $userId): array {
    return callProcRows('CALL sp_vehicle_list(?)', [$userId]);
}

function createQrCode(int $vehicleId, ?int $purchaseId = null, string $callNumber = '', string $autoMessage = ''): array {
    $qrToken = bin2hex(random_bytes(32));
    $callNumber = trim($callNumber);
    $autoMessage = trim($autoMessage);

    $result = callProcRow(
        'CALL sp_qr_create(?, ?, ?, ?, ?)',
        [$vehicleId, $purchaseId, $qrToken, $callNumber === '' ? null : $callNumber, $autoMessage === '' ? null : $autoMessage]
    );

    if (($result['status'] ?? '') === 'NOT_FOUND') {
        throw new InvalidArgumentException('Seçilen araç bulunamadı.');
    }

    $effectiveCallNumber = $callNumber === '' ? ($result['contact_phone'] ?? null) : $callNumber;

    return [
        'id' => (int)($result['id'] ?? 0),
        'vehicle_id' => $vehicleId,
        'vehicleId' => $vehicleId,
        'qr_token' => $qrToken,
        'qrToken' => $qrToken,
        'purchase_id' => isset($result['purchase_id']) ? (int)$result['purchase_id'] : null,
        'purchaseId' => isset($result['purchase_id']) ? (int)$result['purchase_id'] : null,
        'is_active' => 1,
        'isActive' => 1,
        'call_number' => $effectiveCallNumber,
        'callNumber' => $effectiveCallNumber,
        'auto_message' => $autoMessage === '' ? null : $autoMessage,
        'autoMessage' => $autoMessage === '' ? null : $autoMessage,
        'plate_number' => $result['plate_number'] ?? '',
        'brand_model' => $result['brand_model'] ?? '',
        'color' => $result['color'] ?? '',
        'created_at' => date('Y-m-d H:i:s'),
    ];
}

function getQrCodesByUserId(int $userId): array {
    return callProcRows('CALL sp_qr_list_by_user(?)', [$userId]);
}

function getPurchasesByUserId(int $userId): array {
    return callProcRows('CALL sp_purchase_list_by_user(?)', [$userId]);
}

function createPurchase(int $userId, string $packageName, int $quantity = 1, float $amount = 0): array {
    $result = callProcRow(
        'CALL sp_purchase_create(?, ?, ?, ?)',
        [$userId, $packageName, $quantity, $amount]
    );

    return [
        'id' => (int)($result['id'] ?? 0),
        'userId' => $userId,
        'packageName' => $packageName,
        'quantity' => $quantity,
        'amount' => $amount,
    ];
}

function gecerliAracRenkleri(): array {
    return [
        'Beyaz', 'Siyah', 'Gri', 'Gümüş', 'Krem', 'Bej', 'Kırmızı', 'Bordo',
        'Turuncu', 'Sarı', 'Yeşil', 'Turkuaz', 'Mavi', 'Lacivert', 'Mor',
        'Pembe', 'Kahverengi', 'Altın',
    ];
}

function findVehicleByPlate(int $userId, string $plateNumber, int $excludeId = 0): ?array {
    return callProcRow('CALL sp_vehicle_find_by_plate(?, ?, ?)', [$userId, trim($plateNumber), $excludeId]);
}

function getVehicleForOwner(int $vehicleId, int $userId): ?array {
    return callProcRow('CALL sp_vehicle_get_for_owner(?, ?)', [$vehicleId, $userId]);
}

function updateVehicleForOwner(int $vehicleId, int $userId, string $plateNumber, string $brandModel, string $color, string $ownerName, string $contactPhone): bool {
    $result = callProcRow(
        'CALL sp_vehicle_update(?, ?, ?, ?, ?, ?, ?)',
        [
            $vehicleId,
            $userId,
            $plateNumber,
            $brandModel === '' ? null : $brandModel,
            $color === '' ? null : $color,
            $ownerName === '' ? null : $ownerName,
            $contactPhone === '' ? null : $contactPhone,
        ]
    );
    return (int)($result['affected'] ?? 0) > 0;
}

function deleteVehicleForOwner(int $vehicleId, int $userId): bool {
    $result = callProcRow('CALL sp_vehicle_delete(?, ?)', [$vehicleId, $userId]);
    return (int)($result['affected'] ?? 0) > 0;
}

function getActiveQrByToken(string $token): ?array {
    return callProcRow('CALL sp_qr_get_active_by_token(?)', [$token]);
}

function getQrCodeById(int $qrId): ?array {
    return callProcRow('CALL sp_qr_get_by_id(?)', [$qrId]);
}

function incrementQrScanCount(int $qrId): void {
    callProcRows('CALL sp_qr_increment_scan(?)', [$qrId]);
}

function setQrActive(int $qrId, int $userId, bool $active): bool {
    $result = callProcRow('CALL sp_qr_set_active(?, ?, ?)', [$qrId, $userId, $active ? 1 : 0]);
    return (int)($result['affected'] ?? 0) > 0;
}

function rotateQrToken(int $qrId, int $userId): ?array {
    $qrToken = bin2hex(random_bytes(32));
    $result = callProcRow('CALL sp_qr_rotate(?, ?, ?)', [$qrId, $userId, $qrToken]);

    if (($result['status'] ?? '') === 'NOT_FOUND') {
        return null;
    }

    return getQrCodeById($qrId);
}

function deleteQrCodeByOwner(int $qrId, int $userId): bool {
    $result = callProcRow('CALL sp_qr_delete(?, ?)', [$qrId, $userId]);
    return (int)($result['affected'] ?? 0) > 0;
}

function setPlanTier(int $userId, string $plan): bool {
    $result = callProcRow('CALL sp_user_set_plan(?, ?)', [$userId, $plan]);
    return (int)($result['affected'] ?? 0) > 0;
}

function updateUserProfile(int $userId, string $fullName, string $phoneNumber, string $occupation): void {
    callProcRows(
        'CALL sp_user_update_profile(?, ?, ?, ?)',
        [
            $userId,
            trim($fullName),
            trim($phoneNumber) === '' ? null : trim($phoneNumber),
            trim($occupation) === '' ? null : trim($occupation),
        ]
    );
}

function updateUserPassword(int $userId, string $newPassword): void {
    callProcRows('CALL sp_user_update_password(?, ?)', [$userId, password_hash($newPassword, PASSWORD_BCRYPT)]);
}

function verifyCurrentPassword(int $userId, string $password): bool {
    $user = callProcRow('CALL sp_user_get_password(?)', [$userId]);
    if ($user === null) {
        return false;
    }
    if (password_verify($password, (string)$user['password_hash'])) {
        return true;
    }
    if (!empty($user['salt'])) {
        return hash_equals((string)$user['password_hash'], hash_pbkdf2('sha512', $password, (string)$user['salt'], 100000, 128));
    }
    return false;
}

function recordRateLimitAttempt(string $attemptKey): void {
    callProcRows('CALL sp_rate_limit_record(?)', [$attemptKey]);
}

function countRecentRateLimitAttempts(string $attemptKey, int $windowMinutes = 15): int {
    $cutoff = gmdate('Y-m-d H:i:s', time() - ($windowMinutes * 60));
    return (int)callProcCell('CALL sp_rate_limit_count(?, ?)', [$attemptKey, $cutoff]);
}

function createPasswordResetToken(int $userId, int $ttlSeconds = 3600): string {
    $token = bin2hex(random_bytes(32));
    callProcRows(
        'CALL sp_password_reset_create(?, ?, ?)',
        [$userId, hash('sha256', $token), gmdate('Y-m-d H:i:s', time() + $ttlSeconds)]
    );
    return $token;
}

function resetPasswordWithToken(string $rawToken, string $newPassword): array {
    $result = callProcRow(
        'CALL sp_password_reset_consume(?, ?)',
        [hash('sha256', $rawToken), password_hash($newPassword, PASSWORD_BCRYPT)]
    );

    if (($result['status'] ?? '') === 'INVALID') {
        throw new InvalidArgumentException('Şifre sıfırlama bağlantısı geçersiz veya süresi dolmuş.');
    }

    return ['user_id' => (int)($result['user_id'] ?? 0)];
}

function getAdminStats(): array {
    $row = callProcRow('CALL sp_admin_stats()') ?? [];
    return [
        'userCount' => (int)($row['user_count'] ?? 0),
        'vehicleCount' => (int)($row['vehicle_count'] ?? 0),
        'activeQrCount' => (int)($row['active_qr_count'] ?? 0),
        'totalScans' => (int)($row['total_scans'] ?? 0),
    ];
}

function deleteUserById(int $userId): bool {
    $result = callProcRow('CALL sp_admin_user_delete(?)', [$userId]);
    return (int)($result['affected'] ?? 0) > 0;
}

function updateAdminUserFields(int $userId, string $role, string $planTier): bool {
    $result = callProcRow('CALL sp_admin_user_update(?, ?, ?)', [$userId, $role, $planTier]);
    return (int)($result['affected'] ?? 0) > 0;
}

function recordActivityLog(?int $userId, string $actionType, string $description, ?string $ipAddress = null): void {
    try {
        callProcRow(
            'CALL sp_log_create(?, ?, ?, ?)',
            [
                $userId,
                trim($actionType),
                mb_substr(trim($description), 0, 255),
                $ipAddress === null || trim($ipAddress) === '' ? null : mb_substr(trim($ipAddress), 0, 45),
            ]
        );
    } catch (Throwable $e) {
        error_log('[66Vizite] activity-log: ' . $e->getMessage());
    }
}

function getActivityLogs(string $actionType = '', int $userId = 0, int $limit = 200): array {
    return callProcRows(
        'CALL sp_log_list(?, ?, ?)',
        [
            trim($actionType),
            $userId > 0 ? $userId : 0,
            max(1, min(500, $limit)),
        ]
    );
}

function defaultSiteSettings(): array {
    return [
        'hero_line1' => 'Hatalı parkta',
        'hero_line2' => 'anında iletişim.',
        'hero_highlight' => "QR'ı okut, araç sahibine hemen ulaş",
    ];
}

function getSiteSettings(): array {
    $settings = defaultSiteSettings();
    $rows = callProcRows('CALL sp_site_settings_get()');
    foreach ($rows as $row) {
        $key = (string)($row['setting_key'] ?? '');
        if (array_key_exists($key, $settings)) {
            $settings[$key] = (string)($row['setting_value'] ?? $settings[$key]);
        }
    }
    return $settings;
}

function saveSiteSettings(array $values): array {
    $allowedKeys = array_keys(defaultSiteSettings());
    foreach ($allowedKeys as $key) {
        if (array_key_exists($key, $values)) {
            callProcRows('CALL sp_site_setting_set(?, ?)', [$key, trim((string)$values[$key])]);
        }
    }
    return getSiteSettings();
}
