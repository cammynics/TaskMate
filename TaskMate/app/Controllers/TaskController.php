<?php
declare(strict_types=1);

final class TaskController extends Controller
{
    private const STATUSES = ['Pending', 'In Progress', 'Completed'];
    private const PRIORITIES = ['Low', 'Medium', 'High'];

    public function __construct(private Task $tasks, private Category $categories, private ActivityLog $logs) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $filters = [
            'search' => trim((string)($_GET['search'] ?? '')),
            'status' => (string)($_GET['status'] ?? ''),
            'priority' => (string)($_GET['priority'] ?? ''),
            'category_id' => (string)($_GET['category_id'] ?? ''),
        ];
        if (!in_array($filters['status'], self::STATUSES, true)) $filters['status'] = '';
        if (!in_array($filters['priority'], self::PRIORITIES, true)) $filters['priority'] = '';
        $this->render('tasks/index', [
            'tasks' => $this->tasks->filtered($userId, $filters),
            'categories' => $this->categories->all($userId),
            'filters' => $filters,
        ]);
    }

    public function form(?int $taskId = null): void
    {
        $userId = $this->requireAuth();
        $task = $taskId ? $this->tasks->find($userId, $taskId) : null;
        if ($taskId && !$task) {
            flash('error', 'Task not found.');
            $this->redirect('tasks');
        }
        $this->render('tasks/form', [
            'task' => $task,
            'categories' => $this->categories->all($userId),
            'statuses' => self::STATUSES,
            'priorities' => self::PRIORITIES,
        ]);
    }

    public function save(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $taskId = filter_var($_POST['task_id'] ?? null, FILTER_VALIDATE_INT) ?: null;
        $title = trim((string)($_POST['title'] ?? ''));
        $description = trim((string)($_POST['description'] ?? ''));
        $categoryRaw = (string)($_POST['category_id'] ?? '');
        $categoryId = $categoryRaw !== '' && ctype_digit($categoryRaw) ? (int)$categoryRaw : null;
        $priority = (string)($_POST['priority'] ?? 'Medium');
        $status = (string)($_POST['status'] ?? 'Pending');
        $due = trim((string)($_POST['due_date'] ?? ''));
        if ($title === '' || mb_strlen($title) > 150 || strlen($description) > 60000 ||
            !in_array($priority, self::PRIORITIES, true) || !in_array($status, self::STATUSES, true) ||
            !validDate($due) || ($categoryRaw !== '' && $categoryId === null) ||
            ($categoryId !== null && !$this->categories->belongsToUser($userId, $categoryId))) {
            flash('error', 'Please check the task details and try again.');
            $this->redirect('tasks');
        }

        $data = [
            'category_id' => $categoryId,
            'title' => $title,
            'description' => $description !== '' ? $description : null,
            'priority' => $priority,
            'status' => $status,
            'due_date' => $due !== '' ? $due : null,
        ];
        if ($taskId !== null) {
            $existing = $this->tasks->find($userId, $taskId);
            if (!$existing) {
                flash('error', 'Task not found.');
                $this->redirect('tasks');
            }
            $this->tasks->update($userId, $taskId, $data);
            $this->logs->record($userId, $taskId, 'Updated task', 'Updated task: ' . $title);
            flash('success', 'Task updated.');
        } else {
            $newId = $this->tasks->create($userId, $data);
            $this->logs->record($userId, $newId, 'Created task', 'Created task: ' . $title);
            flash('success', 'Task added.');
        }
        $this->redirect('tasks');
    }

    public function delete(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $taskId = filter_var($_POST['task_id'] ?? null, FILTER_VALIDATE_INT);
        $task = $taskId ? $this->tasks->find($userId, $taskId) : null;
        if (!$task) {
            flash('error', 'Task not found.');
        } else {
            $this->logs->record($userId, $taskId, 'Deleted task', 'Deleted task: ' . $task['title']);
            $this->tasks->delete($userId, $taskId);
            flash('success', 'Task deleted.');
        }
        $this->redirect('tasks');
    }

    public function complete(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $taskId = filter_var($_POST['task_id'] ?? null, FILTER_VALIDATE_INT);
        $task = $taskId ? $this->tasks->find($userId, $taskId) : null;
        if (!$task) {
            flash('error', 'Task not found.');
        } else {
            $this->tasks->markCompleted($userId, $taskId);
            $this->logs->record($userId, $taskId, 'Completed task', 'Completed task: ' . $task['title']);
            flash('success', 'Task marked complete.');
        }
        $this->redirect('tasks');
    }
}
