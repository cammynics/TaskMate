<?php
declare(strict_types=1);

final class ActivityController extends Controller
{
    public function __construct(private ActivityLog $logs) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $this->render('activity/index', ['activities' => $this->logs->recent($userId, 100)]);
    }
}
