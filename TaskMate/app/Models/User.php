<?php
declare(strict_types=1);

final class User
{
    public function __construct(private PDO $db) {}

    public function findByLogin(string $login): ?array
    {
        $stmt = $this->db->prepare('SELECT user_id, fullname, username, email, password, created_at FROM users WHERE username = :username OR email = :email LIMIT 1');
        $stmt->execute(['username' => $login, 'email' => $login]);
        return $stmt->fetch() ?: null;
    }

    public function find(int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT user_id, fullname, username, email, created_at FROM users WHERE user_id = ?');
        $stmt->execute([$id]);
        return $stmt->fetch() ?: null;
    }

    public function create(string $fullname, string $username, string $email, string $passwordHash): void
    {
        $stmt = $this->db->prepare('INSERT INTO users (fullname, username, email, password) VALUES (?, ?, ?, ?)');
        $stmt->execute([$fullname, $username, $email, $passwordHash]);
    }

    public function updateProfile(int $id, string $fullname, string $username, string $email): void
    {
        $stmt = $this->db->prepare('UPDATE users SET fullname = ?, username = ?, email = ? WHERE user_id = ?');
        $stmt->execute([$fullname, $username, $email, $id]);
    }

    public function updatePassword(int $id, string $passwordHash): void
    {
        $stmt = $this->db->prepare('UPDATE users SET password = ? WHERE user_id = ?');
        $stmt->execute([$passwordHash, $id]);
    }

    public function passwordHash(int $id): ?string
    {
        $stmt = $this->db->prepare('SELECT password FROM users WHERE user_id = ?');
        $stmt->execute([$id]);
        $hash = $stmt->fetchColumn();
        return is_string($hash) ? $hash : null;
    }
}
