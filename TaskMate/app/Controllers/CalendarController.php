<?php
declare(strict_types=1);

final class CalendarController extends Controller
{
    public function __construct(private Task $tasks) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $dateInput = (string)($_GET['date'] ?? date('Y-m-d'));
        $date = validDate($dateInput) && $dateInput !== '' ? new DateTimeImmutable($dateInput) : new DateTimeImmutable('today');
        $mode = ($_GET['view'] ?? 'month') === 'week' ? 'week' : 'month';
        if ($mode === 'week') {
            $start = $date->modify('monday this week');
            $end = $start->modify('+6 days');
        } else {
            $start = $date->modify('first day of this month');
            $end = $date->modify('last day of this month');
        }
        $firstCell = $start->modify('-' . ((int)$start->format('N') - 1) . ' days');
        $lastCell = $end->modify('+' . (7 - (int)$end->format('N')) . ' days');
        $taskRows = $this->tasks->dueBetween($userId, $firstCell->format('Y-m-d'), $lastCell->format('Y-m-d'));
        $byDate = [];
        foreach ($taskRows as $task) $byDate[$task['due_date']][] = $task;
        $selectedDate = (string)($_GET['selected'] ?? $date->format('Y-m-d'));
        if (!validDate($selectedDate) || $selectedDate === '') $selectedDate = $date->format('Y-m-d');
        $prev = $mode === 'week' ? $date->modify('-1 week') : $date->modify('-1 month');
        $next = $mode === 'week' ? $date->modify('+1 week') : $date->modify('+1 month');
        $this->render('calendar/index', compact('date', 'mode', 'start', 'end', 'firstCell', 'lastCell', 'byDate', 'selectedDate', 'prev', 'next'));
    }
}
