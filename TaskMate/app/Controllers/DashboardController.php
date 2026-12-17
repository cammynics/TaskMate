<?php
declare(strict_types=1);

final class DashboardController extends Controller
{
    public function __construct(private Task $tasks, private ActivityLog $logs) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $this->render('dashboard/index', [
            'stats' => $this->tasks->dashboardStats($userId),
            'upcoming' => $this->tasks->upcoming($userId),
            'recentTasks' => $this->tasks->recent($userId),
            'activities' => $this->logs->recent($userId, 5),
        ]);
    }
}
