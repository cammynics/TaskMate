<?php
declare(strict_types=1);

final class ActivityLog
{
    public function __construct(private PDO $db) {}

    public function record(int $userId, ?int $taskId, string $type, string $description): void
    {
        $stmt = $this->db->prepare('INSERT INTO activity_logs (user_id, task_id, activity_type, activity_description) VALUES (?, ?, ?, ?)');
        $stmt->execute([$userId, $taskId, $type, mb_substr($description, 0, 255)]);
    }

    public function recent(int $userId, int $limit = 30, int $offset = 0): array
    {
        $stmt = $this->db->prepare('SELECT log_id, task_id, activity_type, activity_description, activity_date FROM activity_logs WHERE user_id = :user_id ORDER BY activity_date DESC, log_id DESC LIMIT :limit OFFSET :offset');
        $stmt->bindValue(':user_id', $userId, PDO::PARAM_INT);
        $stmt->bindValue(':limit', max(1, min(100, $limit)), PDO::PARAM_INT);
        $stmt->bindValue(':offset', max(0, $offset), PDO::PARAM_INT);
        $stmt->execute();
        return $stmt->fetchAll();
    }

    public function count(int $userId): int
    {
        $stmt = $this->db->prepare('SELECT COUNT(*) FROM activity_logs WHERE user_id = ?');
        $stmt->execute([$userId]);
        return (int)$stmt->fetchColumn();
    }
}
