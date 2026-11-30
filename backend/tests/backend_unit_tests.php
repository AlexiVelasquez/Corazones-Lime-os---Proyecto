<?php
declare(strict_types=1);

require_once __DIR__ . '/../domain_rules.php';

$passed = 0;
$failed = 0;

function test_case(string $id, string $description, callable $test): void
{
    global $passed, $failed;
    try {
        if ($test() !== true) {
            throw new RuntimeException('La aserción devolvió false.');
        }
        $passed++;
        echo "PASS {$id} — {$description}" . PHP_EOL;
    } catch (Throwable $error) {
        $failed++;
        echo "FAIL {$id} — {$description}: {$error->getMessage()}" . PHP_EOL;
    }
}

test_case('BE-001', 'acepta correo válido', fn() => backend_valid_email('persona@calidad.pe'));
test_case('BE-002', 'rechaza correo sin dominio', fn() => !backend_valid_email('persona@'));
test_case('BE-003', 'acepta teléfono peruano de nueve dígitos', fn() => backend_valid_phone('987654321'));
test_case('BE-004', 'rechaza teléfono demasiado corto', fn() => !backend_valid_phone('123'));
test_case('BE-005', 'acepta contraseña que cumple la política', fn() => backend_valid_password('Prueba123'));
test_case('BE-006', 'rechaza contraseña sin mayúscula', fn() => !backend_valid_password('prueba123'));
test_case('BE-007', 'rechaza contraseña sin número', fn() => !backend_valid_password('PruebaSegura'));
test_case('BE-008', 'permite registro público de donante', fn() => backend_valid_public_role('donante'));
test_case('BE-009', 'permite registro público de albergue', fn() => backend_valid_public_role('albergue'));
test_case('BE-010', 'bloquea registro público de administrador', fn() => !backend_valid_public_role('admin'));
test_case('BE-011', 'acepta la cantidad mínima', fn() => backend_valid_donation_quantity(1));
test_case('BE-012', 'acepta la cantidad máxima', fn() => backend_valid_donation_quantity(1000));
test_case('BE-013', 'rechaza cantidad cero', fn() => !backend_valid_donation_quantity(0));
test_case('BE-014', 'rechaza cantidad decimal', fn() => !backend_valid_donation_quantity(1.5));
test_case('BE-015', 'acepta entrega en punto de recojo', fn() => backend_valid_delivery_method('dropoff'));
test_case('BE-016', 'rechaza un método desconocido', fn() => !backend_valid_delivery_method('mensajeria'));
test_case('BE-017', 'admin asigna donación pendiente', fn() => backend_can_transition_donation('admin', 'admin', 'esperanza', 'Pendiente', 'En tránsito'));
test_case('BE-018', 'albergue confirma su propia recepción', fn() => backend_can_transition_donation('albergue', 'esperanza', 'esperanza', 'En tránsito', 'Entregado'));
test_case('BE-019', 'albergue no modifica donación ajena', fn() => !backend_can_transition_donation('albergue', 'patitas', 'esperanza', 'En tránsito', 'Entregado'));
test_case('BE-020', 'donante no cambia estados logísticos', fn() => !backend_can_transition_donation('donante', 'carlos', 'esperanza', 'Pendiente', 'En tránsito'));
test_case('BE-021', 'elimina intentos vencidos y conserva los activos', fn() => backend_active_attempts([100, 450, 499], 500, 60) === [450, 499]);
test_case('BE-022', 'descarta marcas de tiempo inválidas', fn() => backend_active_attempts(['490', null, 495], 500, 60) === [495]);
test_case('BE-023', 'no bloquea antes del máximo permitido', fn() => !backend_rate_limit_reached([480, 490], 3));
test_case('BE-024', 'bloquea cuando se alcanza el tercer fallo', fn() => backend_rate_limit_reached([470, 480, 490], 3));
test_case('BE-025', 'excluye el intento ubicado exactamente en el límite vencido', fn() => backend_active_attempts([440, 441], 500, 60) === [441]);
test_case('BE-026', 'acepta HTTPS directo', fn() => backend_is_https(['HTTPS' => 'on']));
test_case('BE-027', 'acepta HTTPS de un proxy confiado', fn() => backend_is_https([
    'HTTP_X_FORWARDED_PROTO' => 'https',
], true));
test_case('BE-028', 'no confía en forwarded proto sin autorización', fn() => !backend_is_https([
    'HTTP_X_FORWARDED_PROTO' => 'https',
]));
test_case('BE-029', 'normaliza el correo al agrupar intentos de la misma IP', fn() =>
    backend_login_bucket(' Usuario@Calidad.pe ', '127.0.0.1') ===
    backend_login_bucket('usuario@calidad.pe', '127.0.0.1')
);
test_case('BE-030', 'separa intentos provenientes de distintas IP', fn() =>
    backend_login_bucket('usuario@calidad.pe', '127.0.0.1') !==
    backend_login_bucket('usuario@calidad.pe', '127.0.0.2')
);
test_case('BE-031', 'usa la IP del proxy confiable para un bucket estable', fn() =>
    backend_client_address([
        'REMOTE_ADDR' => '10.0.0.15',
        'HTTP_X_FORWARDED_FOR' => '203.0.113.25, 10.0.0.15',
    ], true) === '203.0.113.25'
);
test_case('BE-032', 'ignora forwarded for cuando el proxy no es confiable', fn() =>
    backend_client_address([
        'REMOTE_ADDR' => '192.0.2.44',
        'HTTP_X_FORWARDED_FOR' => '203.0.113.25',
    ]) === '192.0.2.44'
);
test_case('BE-033', 'descarta una IP reenviada inválida', fn() =>
    backend_client_address([
        'REMOTE_ADDR' => '192.0.2.44',
        'HTTP_X_FORWARDED_FOR' => 'valor-invalido',
    ], true) === '192.0.2.44'
);

echo PHP_EOL . "Resumen: {$passed} aprobadas, {$failed} fallidas, " . ($passed + $failed) . ' ejecutadas.' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
