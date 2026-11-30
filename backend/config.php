<?php
declare(strict_types=1);

function database(): PDO
{
    static $connection = null;
    if ($connection instanceof PDO) {
        return $connection;
    }

    $localFile = __DIR__ . '/config.local.php';
    $local = file_exists($localFile) ? require $localFile : [];
    // Las variables de entorno tienen prioridad para permitir despliegues y
    // pruebas aisladas sin modificar ni copiar credenciales locales.
    $host = getenv('DB_HOST') ?: (getenv('MYSQLHOST') ?: ($local['host'] ?? '127.0.0.1'));
    $port = getenv('DB_PORT') ?: (getenv('MYSQLPORT') ?: ($local['port'] ?? '3306'));
    $name = getenv('DB_NAME') ?: (getenv('MYSQLDATABASE') ?: ($local['name'] ?? 'corazones_limenos'));
    $user = getenv('DB_USER') ?: (getenv('MYSQLUSER') ?: ($local['user'] ?? 'root'));
    $password = getenv('DB_PASSWORD') !== false ? (string) getenv('DB_PASSWORD')
        : (getenv('MYSQLPASSWORD') !== false ? (string) getenv('MYSQLPASSWORD') : ($local['password'] ?? ''));

    $dsn = "mysql:host={$host};port={$port};dbname={$name};charset=utf8mb4";
    $options = [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ];
    $sslCa = $local['ssl_ca'] ?? (getenv('DB_SSL_CA') ?: '');
    if ($sslCa !== '') {
        $options[PDO::MYSQL_ATTR_SSL_CA] = $sslCa;
        if (defined('PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT')) {
            $options[PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] = getenv('DB_SSL_VERIFY_SERVER_CERT') !== '0';
        }
    }
    $connection = new PDO($dsn, $user, $password, $options);

    return $connection;
}
