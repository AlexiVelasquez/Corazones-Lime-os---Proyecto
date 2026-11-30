<?php
declare(strict_types=1);

require_once __DIR__ . '/../config.php';
require_once __DIR__ . '/../domain_rules.php';
require_once __DIR__ . '/../database_session_handler.php';
require_once __DIR__ . '/../persistent_login_attempt_store.php';

$database = database();
$bucket = backend_login_bucket('prueba-integracion@calidad.pe', '192.0.2.10');
$sessionId = 'codex-persistent-auth-test';
$store = new PersistentLoginAttemptStore($database);
$handler = new DatabaseSessionHandler($database, 1800);

try {
    $store->clear($bucket);
    $counts = [
        $store->recordFailure($bucket, 600),
        $store->recordFailure($bucket, 600),
        $store->recordFailure($bucket, 600),
    ];
    if ($counts !== [1, 2, 3]) {
        throw new RuntimeException('El contador persistente no produjo 1, 2 y 3 intentos.');
    }

    $handler->destroy($sessionId);
    if (!$handler->write($sessionId, 'user_id|s:5:"admin";')) {
        throw new RuntimeException('No se pudo persistir la sesión.');
    }
    if ($handler->read($sessionId) !== 'user_id|s:5:"admin";') {
        throw new RuntimeException('La sesión persistida no pudo recuperarse.');
    }
    if (!$handler->destroy($sessionId) || $handler->read($sessionId) !== '') {
        throw new RuntimeException('La sesión no fue invalidada al cerrar sesión.');
    }

    echo "PASS AUTH-INT-001 — intentos persistentes 1,2,3\n";
    echo "PASS AUTH-INT-002 — sesión persistente recuperable e invalidable\n";
} finally {
    $store->clear($bucket);
    $handler->destroy($sessionId);
}
