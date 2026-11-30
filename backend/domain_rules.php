<?php
declare(strict_types=1);

/** Reglas puras del backend: no acceden a sesión, red ni base de datos. */
function backend_valid_email(string $email): bool
{
    return strlen($email) <= 160 && filter_var(trim($email), FILTER_VALIDATE_EMAIL) !== false;
}

function backend_valid_phone(string $phone): bool
{
    return preg_match('/^\+?[\d\s]{9,15}$/', trim($phone)) === 1;
}

function backend_valid_password(string $password): bool
{
    return strlen($password) >= 8
        && strlen($password) <= 128
        && preg_match('/[a-z]/', $password) === 1
        && preg_match('/[A-Z]/', $password) === 1
        && preg_match('/\d/', $password) === 1;
}

function backend_valid_public_role(string $role): bool
{
    return in_array($role, ['donante', 'albergue'], true);
}

function backend_valid_donation_quantity(mixed $quantity): bool
{
    return filter_var($quantity, FILTER_VALIDATE_INT, [
        'options' => ['min_range' => 1, 'max_range' => 1000],
    ]) !== false;
}

function backend_valid_delivery_method(string $method): bool
{
    return in_array($method, ['dropoff', 'pickup'], true);
}

/** Conserva únicamente intentos válidos dentro de la ventana de tiempo. */
function backend_active_attempts(array $attempts, int $now, int $windowSeconds): array
{
    return array_values(array_filter(
        $attempts,
        static fn(mixed $timestamp): bool => is_int($timestamp)
            && $timestamp > $now - $windowSeconds
            && $timestamp <= $now
    ));
}

function backend_rate_limit_reached(array $activeAttempts, int $maximum): bool
{
    return $maximum > 0 && count($activeAttempts) >= $maximum;
}

/** Crea una clave estable por correo e IP sin almacenar esos datos en claro. */
function backend_login_bucket(string $email, string $address): string
{
    return hash('sha256', strtolower(trim($email)) . '|' . trim($address));
}

/**
 * Obtiene una dirección estable para límites de acceso.
 *
 * X-Forwarded-For solo se acepta cuando la aplicación confirmó que está detrás
 * de un proxy confiable. Esto evita que un cliente pueda cambiar el bucket
 * enviando ese encabezado por su cuenta.
 */
function backend_client_address(array $server, bool $trustForwardedFor = false): string
{
    if ($trustForwardedFor) {
        $forwarded = explode(',', (string) ($server['HTTP_X_FORWARDED_FOR'] ?? ''));
        $candidate = trim($forwarded[0] ?? '');
        if (filter_var($candidate, FILTER_VALIDATE_IP) !== false) {
            return $candidate;
        }
    }

    $remote = trim((string) ($server['REMOTE_ADDR'] ?? ''));
    return filter_var($remote, FILTER_VALIDATE_IP) !== false ? $remote : 'unknown';
}

/** Reconoce HTTPS directo o el encabezado de un proxy expresamente confiado. */
function backend_is_https(array $server, bool $trustForwardedProto = false): bool
{
    $direct = !empty($server['HTTPS']) && strtolower((string) $server['HTTPS']) !== 'off';
    if ($direct) {
        return true;
    }
    if (!$trustForwardedProto) {
        return false;
    }
    $forwarded = explode(',', strtolower((string) ($server['HTTP_X_FORWARDED_PROTO'] ?? '')))[0];
    return trim($forwarded) === 'https';
}

function backend_can_transition_donation(
    string $actorRole,
    string $actorId,
    string $shelterId,
    string $currentStatus,
    string $nextStatus
): bool {
    if ($actorRole === 'admin') {
        return $currentStatus === 'Pendiente' && $nextStatus === 'En tránsito';
    }
    return $actorRole === 'albergue'
        && hash_equals($shelterId, $actorId)
        && $currentStatus === 'En tránsito'
        && $nextStatus === 'Entregado';
}
