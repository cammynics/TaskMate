<?php
declare(strict_types=1);

final class Task
{
    public function __construct(private PDO $db) {}

    public function filtered(int $userId, array $filters = [], ?int $limit = null, int $offset = 0): array
    {
        [$where, $params] = $this->filterConditions($userId, $filters);
        $sql = 'SELECT t.*, c.category_name FROM tasks t LEFT JOIN categories c ON c.category_id = t.category_id AND c.user_id = t.user_id' . $where;
        $sql .= ' ORDER BY (t.status = "Completed") ASC, t.due_date IS NULL ASC, t.due_date ASC, t.updated_at DESC';
        if ($limit !== null) {
            $sql .= ' LIMIT :limit OFFSET :offset';
            $stmt = $this->db->prepare($sql);
            $stmt->bindValue(':limit', max(1, min(100, $limit)), PDO::PARAM_INT);
            $stmt->bindValue(':offset', max(0, $offset), PDO::PARAM_INT);
            foreach ($params as $key => $value) {
                $stmt->bindValue(':' . $key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
            }
            $stmt->execute();
            return $stmt->fetchAll();
        }
        $stmt = $this->db->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll();
    }

    public function countFiltered(int $userId, array $filters = []): int
    {
        [$where, $params] = $this->filterConditions($userId, $filters);
        $stmt = $this->db->prepare('SELECT COUNT(*) FROM tasks t' . $where);
        $stmt->execute($params);
        return (int)$stmt->fetchColumn();
    }

    private function filterConditions(int $userId, array $filters): array
    {
        $where = ' WHERE t.user_id = :user_id';
        $params = ['user_id' => $userId];
        foreach (['status', 'priority'] as $field) {
            if (($filters[$field] ?? '') !== '') {
                $where .= " AND t.{$field} = :{$field}";
                $params[$field] = $filters[$field];
            }
        }
        if (($filters['category_id'] ?? '') !== '' && ctype_digit((string)$filters['category_id'])) {
            $where .= ' AND t.category_id = :category_id';
            $params['category_id'] = (int)$filters['category_id'];
        }
        if (!empty($filters['search'])) {
            $where .= ' AND (t.title LIKE :search_title OR t.description LIKE :search_description)';
            $params['search_title'] = '%' . $filters['search'] . '%';
            $params['search_description'] = '%' . $filters['search'] . '%';
        }
        return [$where, $params];
    }

    public function find(int $userId, int $taskId): ?array
    {
        $stmt = $this->db->prepare('SELECT t.*, c.category_name FROM tasks t LEFT JOIN categories c ON c.category_id = t.category_id AND c.user_id = t.user_id WHERE t.task_id = ? AND t.user_id = ?');
        $stmt->execute([$taskId, $userId]);
        return $stmt->fetch() ?: null;
    }

    public function create(int $userId, array $data): int
    {
        $stmt = $this->db->prepare('INSERT INTO tasks (user_id, category_id, title, description, priority, status, due_date) VALUES (?, ?, ?, ?, ?, ?, ?)');
        $stmt->execute([$userId, $data['category_id'], $data['title'], $data['description'], $data['priority'], $data['status'], $data['due_date']]);
        return (int)$this->db->lastInsertId();
    }

    public function update(int $userId, int $taskId, array $data): bool
    {
        $stmt = $this->db->prepare('UPDATE tasks SET category_id = ?, title = ?, description = ?, priority = ?, status = ?, due_date = ? WHERE task_id = ? AND user_id = ?');
        $stmt->execute([$data['category_id'], $data['title'], $data['description'], $data['priority'], $data['status'], $data['due_date'], $taskId, $userId]);
        return $stmt->rowCount() > 0;
    }

    public function delete(int $userId, int $taskId): bool
    {
        $stmt = $this->db->prepare('DELETE FROM tasks WHERE task_id = ? AND user_id = ?');
        $stmt->execute([$taskId, $userId]);
        return $stmt->rowCount() > 0;
    }

    public function markCompleted(int $userId, int $taskId): bool
    {
        $stmt = $this->db->prepare('UPDATE tasks SET status = "Completed" WHERE task_id = ? AND user_id = ?');
        $stmt->execute([$taskId, $userId]);
        return $stmt->rowCount() > 0;
    }

    public function dashboardStats(int $userId): array
    {
        $stmt = $this->db->prepare("SELECT COUNT(*) AS total, SUM(status = 'Pending') AS pending, SUM(status = 'In Progress') AS in_progress, SUM(status = 'Completed') AS completed, SUM(status <> 'Completed' AND due_date < CURDATE()) AS overdue FROM tasks WHERE user_id = ?");
        $stmt->execute([$userId]);
        return array_map(static fn($v) => (int)($v ?? 0), $stmt->fetch() ?: []);
    }

    public function dueBetween(int $userId, string $start, string $end): array
    {
        $stmt = $this->db->prepare('SELECT t.*, c.category_name FROM tasks t LEFT JOIN categories c ON c.category_id = t.category_id AND c.user_id = t.user_id WHERE t.user_id = ? AND t.due_date BETWEEN ? AND ? ORDER BY t.due_date, t.priority DESC');
        $stmt->execute([$userId, $start, $end]);
        return $stmt->fetchAll();
    }

    public function upcoming(int $userId, int $limit = 6): array
    {
        $stmt = $this->db->prepare('SELECT task_id, title, due_date, priority, status FROM tasks WHERE user_id = ? AND status <> "Completed" AND due_date >= CURDATE() ORDER BY due_date LIMIT ' . max(1, min(20, $limit)));
        $stmt->execute([$userId]);
        return $stmt->fetchAll();
    }

    public function recent(int $userId, int $limit = 5): array
    {
        $stmt = $this->db->prepare('SELECT t.task_id, t.title, t.status, t.updated_at, c.category_name FROM tasks t LEFT JOIN categories c ON c.category_id = t.category_id AND c.user_id = t.user_id WHERE t.user_id = ? ORDER BY t.updated_at DESC LIMIT ' . max(1, min(20, $limit)));
        $stmt->execute([$userId]);
        return $stmt->fetchAll();
    }
}
