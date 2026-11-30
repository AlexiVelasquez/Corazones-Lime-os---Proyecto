<?php
declare(strict_types=1);

/** Almacén persistente de fallos de acceso independiente de cookies/sesiones. */
final class PersistentLoginAttemptStore
{
    public function __construct(private readonly PDO $database)
    {
    }

    public function prune(string $bucket, int $windowSeconds): void
    {
        $windowSeconds = max(1, $windowSeconds);
        $statement = $this->database->prepare(
            "DELETE FROM intentos_login
             WHERE bucket = :bucket AND intento_en <= DATE_SUB(NOW(), INTERVAL {$windowSeconds} SECOND)"
        );
        $statement->execute(['bucket' => $bucket]);
    }

    public function failureCount(string $bucket): int
    {
        $statement = $this->database->prepare('SELECT COUNT(*) FROM intentos_login WHERE bucket = :bucket');
        $statement->execute(['bucket' => $bucket]);
        return (int) $statement->fetchColumn();
    }

    public function recordFailure(string $bucket, int $windowSeconds): int
    {
        $this->prune($bucket, $windowSeconds);
        $statement = $this->database->prepare('INSERT INTO intentos_login (bucket) VALUES (:bucket)');
        $statement->execute(['bucket' => $bucket]);
        return $this->failureCount($bucket);
    }

    public function clear(string $bucket): void
    {
        $statement = $this->database->prepare('DELETE FROM intentos_login WHERE bucket = :bucket');
        $statement->execute(['bucket' => $bucket]);
    }
}
