<?php
declare(strict_types=1);

require_once __DIR__ . '/../auth.php';

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    $admin = require_admin();
    $adminId = (int)$admin['id'];
    $adminRole = (string)($admin['role'] ?? 'admin');

    if ($method === 'GET') {
        json_response([
            'success' => true,
            'current_user_role' => $adminRole,
            'stats' => getAdminStats(),
            'users' => getAllUsers()
        ]);
    }

    if ($method === 'POST') {
        $data = read_json_body();
        $action = trim((string)($data['action'] ?? ''));
        $targetId = (int)($data['user_id'] ?? $data['userId'] ?? 0);

        if ($action === 'update') {
            $targetUser = getUserById($targetId);
            if ($targetId <= 0 || $targetUser === null) {
                json_response(['success' => false, 'message' => 'Kullanıcı bulunamadı.'], 404);
            }

            $currentRole = (string)($targetUser['role'] ?? 'user');
            $role = trim((string)($data['role'] ?? ''));
            if ($role === '') {
                $role = $currentRole;
            }
            $plan = trim((string)($data['plan_tier'] ?? $data['plan'] ?? ''));

            if (!in_array($role, ['root', 'admin', 'user'], true)) {
                json_response(['success' => false, 'message' => 'Geçersiz rol seçimi.'], 400);
            }

            if (!in_array($plan, ['free', 'pro', 'business'], true)) {
                json_response(['success' => false, 'message' => 'Geçersiz plan seçimi.'], 400);
            }

            // Yönetici (admin) üst yöneticinin (root) bilgilerini değiştiremez.
            if ($currentRole === 'root' && $adminRole !== 'root') {
                json_response(['success' => false, 'message' => 'Üst yönetici (Root) hesabı değiştirilemez.'], 403);
            }

            // Root rolü yalnızca mevcut root hesabında kalabilir; başkasına atanamaz.
            if ($role === 'root' && $targetId !== $adminId) {
                json_response(['success' => false, 'message' => 'Root yetkisi başka bir kullanıcıya atanamaz.'], 400);
            }

            // Yetki Sınırı: Rol atama/değiştirme yalnızca Root Admin tarafından yapılabilir
            if ($role !== $currentRole) {
                require_root();
            }

            if ($targetId === $adminId && $role !== $adminRole) {
                json_response(['success' => false, 'message' => 'Kendi yöneticilik yetkinizi kaldıramazsınız.'], 400);
            }

            updateAdminUserFields($targetId, $role, $plan);
            json_response(['success' => true, 'message' => 'Kullanıcı bilgileri güncellendi.']);
        }

        if ($action === 'delete') {
            // Yetki Sınırı: Kullanıcı ve veri silme yalnızca Root Admin tarafından yapılabilir
            require_root();

            if ($targetId <= 0) {
                json_response(['success' => false, 'message' => 'Geçersiz istek.'], 400);
            }
            if ($targetId === $adminId) {
                json_response(['success' => false, 'message' => 'Kendi hesabınızı silemezsiniz.'], 400);
            }
            if (!deleteUserById($targetId)) {
                json_response(['success' => false, 'message' => 'Kullanıcı bulunamadı.'], 404);
            }
            json_response(['success' => true, 'message' => 'Kullanıcı ve tüm verileri silindi.']);
        }

        json_response(['success' => false, 'message' => 'Geçersiz işlem.'], 400);
    }

    json_response(['success' => false, 'message' => 'Desteklenmeyen istek metodu.'], 405);
} catch (Throwable $e) {
    handle_api_error('admin-users', $e);
}
