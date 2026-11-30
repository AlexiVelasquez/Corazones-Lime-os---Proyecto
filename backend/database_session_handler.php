<?php
declare(strict_types=1);

/**
 * Persiste las sesiones en MySQL para conservar la autenticación cuando el
 * contenedor se reinicia o Railway despliega una nueva instancia.
 */
final class DatabaseSessionHandler implements SessionHandlerInterface
{
    public function __construct(
        private readonly PDO $database,
        private readonly int $lifetimeSeconds = 1800
    ) {
    }

    public function open(string $path, string $name): bool
    {
        return true;
    }

    public function close(): bool
    {
        return true;
    }

    public function read(string $id): string|false
    {
        $statement = $this->database->prepare(
            'SELECT datos FROM sesiones_php WHERE id = :id AND expira_en > NOW()'
        );
        $statement->execute(['id' => $id]);
        $data = $statement->fetchColumn();
        return $data === false ? '' : (string) $data;
    }

    public function write(string $id, string $data): bool
    {
        $expiresAt = date('Y-m-d H:i:s', time() + $this->lifetimeSeconds);
        $statement = $this->database->prepare(
            'INSERT INTO sesiones_php (id, datos, expira_en)
             VALUES (:id, :datos, :expira_en)
             ON DUPLICATE KEY UPDATE datos = VALUES(datos), expira_en = VALUES(expira_en)'
        );
        return $statement->execute([
            'id' => $id,
            'datos' => $data,
            'expira_en' => $expiresAt,
        ]);
    }

    public function destroy(string $id): bool
    {
        $statement = $this->database->prepare('DELETE FROM sesiones_php WHERE id = :id');
        return $statement->execute(['id' => $id]);
    }

    public function gc(int $max_lifetime): int|false
    {
        return $this->database->exec('DELETE FROM sesiones_php WHERE expira_en <= NOW()');
    }
}
