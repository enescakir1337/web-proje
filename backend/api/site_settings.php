<?php
declare(strict_types=1);

require_once __DIR__ . '/../auth.php';

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

try {
    if ($method === 'GET') {
        json_response([
            'success' => true,
            'settings' => getSiteSettings(),
            'defaults' => defaultSiteSettings(),
        ]);
    }

    if ($method === 'POST') {
        require_admin();
        $data = read_json_body();

        $line1 = trim((string)($data['hero_line1'] ?? $data['heroLine1'] ?? ''));
        $line2 = trim((string)($data['hero_line2'] ?? $data['heroLine2'] ?? ''));
        $highlight = trim((string)($data['hero_highlight'] ?? $data['heroHighlight'] ?? ''));

        if ($line1 === '' || $line2 === '' || $highlight === '') {
            json_response(['success' => false, 'message' => 'Tüm başlık satırları doldurulmalıdır.'], 400);
        }

        if (mb_strlen($line1) > 120 || mb_strlen($line2) > 120 || mb_strlen($highlight) > 160) {
            json_response(['success' => false, 'message' => 'Satırlar izin verilen karakter sınırını aşıyor.'], 400);
        }

        $saved = saveSiteSettings([
            'hero_line1' => $line1,
            'hero_line2' => $line2,
            'hero_highlight' => $highlight,
        ]);

        json_response([
            'success' => true,
            'message' => 'Duyuru yazısı güncellendi.',
            'settings' => $saved,
        ]);
    }

    json_response(['success' => false, 'message' => 'Desteklenmeyen istek metodu.'], 405);
} catch (Throwable $e) {
    handle_api_error('site-settings', $e);
}
