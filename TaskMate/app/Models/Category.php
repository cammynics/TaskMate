<?php
declare(strict_types=1);

final class Category
{
    public function __construct(private PDO $db) {}

    public function all(int $userId): array
    {
        $stmt = $this->db->prepare('SELECT c.category_id, c.category_name, c.description, c.created_at, COUNT(t.task_id) AS task_count FROM categories c LEFT JOIN tasks t ON t.category_id = c.category_id AND t.user_id = c.user_id WHERE c.user_id = ? GROUP BY c.category_id ORDER BY c.category_name');
        $stmt->execute([$userId]);
        return $stmt->fetchAll();
    }

    public function find(int $userId, int $id): ?array
    {
        $stmt = $this->db->prepare('SELECT c.category_id, c.category_name, c.description, c.created_at, COUNT(t.task_id) AS task_count FROM categories c LEFT JOIN tasks t ON t.category_id = c.category_id AND t.user_id = c.user_id WHERE c.user_id = ? AND c.category_id = ? GROUP BY c.category_id');
        $stmt->execute([$userId, $id]);
        return $stmt->fetch() ?: null;
    }

    public function create(int $userId, string $name, ?string $description): void
    {
        $stmt = $this->db->prepare('INSERT INTO categories (user_id, category_name, description) VALUES (?, ?, ?)');
        $stmt->execute([$userId, $name, $description]);
    }

    public function update(int $userId, int $id, string $name, ?string $description): bool
    {
        $stmt = $this->db->prepare('UPDATE categories SET category_name = ?, description = ? WHERE category_id = ? AND user_id = ?');
        $stmt->execute([$name, $description, $id, $userId]);
        return $stmt->rowCount() > 0;
    }

    public function delete(int $userId, int $id): bool
    {
        $stmt = $this->db->prepare('DELETE FROM categories WHERE category_id = ? AND user_id = ? AND NOT EXISTS (SELECT 1 FROM tasks WHERE tasks.category_id = categories.category_id AND tasks.user_id <> categories.user_id)');
        $stmt->execute([$id, $userId]);
        return $stmt->rowCount() > 0;
    }

    public function hasForeignTaskReferences(int $userId, int $id): bool
    {
        $stmt = $this->db->prepare('SELECT 1 FROM categories c JOIN tasks t ON t.category_id = c.category_id WHERE c.category_id = ? AND c.user_id = ? AND t.user_id <> c.user_id LIMIT 1');
        $stmt->execute([$id, $userId]);
        return (bool)$stmt->fetchColumn();
    }

    public function belongsToUser(int $userId, int $id): bool
    {
        $stmt = $this->db->prepare('SELECT 1 FROM categories WHERE category_id = ? AND user_id = ?');
        $stmt->execute([$id, $userId]);
        return (bool)$stmt->fetchColumn();
    }
}
