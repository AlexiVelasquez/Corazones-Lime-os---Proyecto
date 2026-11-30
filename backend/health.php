<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    header('Allow: GET');
    http_response_code(405);
    echo json_encode(['ok' => false, 'error' => 'Método no permitido.']);
    exit;
}

try {
    database()->query('SELECT 1');
    http_response_code(200);
    echo json_encode(['ok' => true, 'database' => 'connected']);
} catch (Throwable) {
    http_response_code(503);
    echo json_encode(['ok' => false, 'database' => 'unavailable']);
}
