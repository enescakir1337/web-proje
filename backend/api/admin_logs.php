<?php
declare(strict_types=1);

require_once __DIR__ . '/../auth.php';

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    require_admin();

    if ($method !== 'GET') {
        json_response(['success' => false, 'message' => 'Desteklenmeyen istek metodu.'], 405);
    }

    $allowedActions = ['', 'register', 'login', 'purchase', 'qr_create', 'vehicle_add'];
    $actionType = trim((string)($_GET['action_type'] ?? $_GET['actionType'] ?? ''));
    if (!in_array($actionType, $allowedActions, true)) {
        json_response(['success' => false, 'message' => 'Geçersiz log türü filtresi.'], 400);
    }

    $userId = (int)($_GET['user_id'] ?? $_GET['userId'] ?? 0);
    $limit = (int)($_GET['limit'] ?? 200);
    $limit = max(1, min(500, $limit));

    $logs = getActivityLogs($actionType, $userId, $limit);

    json_response([
        'success' => true,
        'logs' => $logs,
    ]);
} catch (Throwable $e) {
    handle_api_error('admin-logs', $e);
}
