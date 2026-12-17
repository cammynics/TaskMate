<div class="page-heading heading-with-action">
    <div><div class="eyebrow">MAKE TIME FOR IT</div><h1>Calendar</h1><p class="muted">See your deadlines, week by week or month by month.</p></div>
    <div class="calendar-switch"><a class="<?= $mode === 'month' ? 'selected' : '' ?>" href="<?= e(url('calendar', ['view' => 'month', 'date' => $date->format('Y-m-d')])) ?>">Month</a><a class="<?= $mode === 'week' ? 'selected' : '' ?>" href="<?= e(url('calendar', ['view' => 'week', 'date' => $date->format('Y-m-d')])) ?>">Week</a></div>
</div>
<section class="panel calendar-panel">
    <div class="calendar-toolbar">
        <div class="calendar-nav"><a class="icon-button" aria-label="Previous <?= e($mode) ?>" href="<?= e(url('calendar', ['view' => $mode, 'date' => $prev->format('Y-m-d')])) ?>">‹</a><h2><?= e($mode === 'month' ? $date->format('F Y') : $start->format('M j') . ' – ' . $end->format('M j, Y')) ?></h2><a class="icon-button" aria-label="Next <?= e($mode) ?>" href="<?= e(url('calendar', ['view' => $mode, 'date' => $next->format('Y-m-d')])) ?>">›</a></div>
        <a class="text-link" href="<?= e(url('calendar', ['view' => $mode, 'date' => date('Y-m-d')])) ?>">Today</a>
    </div>
    <div class="calendar-grid">
        <?php foreach (['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'] as $weekday): ?><div class="calendar-weekday"><?= e($weekday) ?></div><?php endforeach ?>
        <?php for ($day = $firstCell; $day <= $lastCell; $day = $day->modify('+1 day')):
            $key = $day->format('Y-m-d');
            $outside = $mode === 'month' && $day->format('m') !== $date->format('m');
        ?>
            <a class="calendar-day <?= $outside ? 'outside-month' : '' ?> <?= $key === date('Y-m-d') ? 'today' : '' ?> <?= $key === $selectedDate ? 'day-selected' : '' ?>" href="<?= e(url('calendar', ['view' => $mode, 'date' => $date->format('Y-m-d'), 'selected' => $key])) ?>">
                <span class="day-number"><?= e($day->format('j')) ?></span>
                <?php foreach (array_slice($byDate[$key] ?? [], 0, 3) as $task): ?><span class="calendar-event event-<?= e(strtolower($task['priority'])) ?>"><?= e($task['title']) ?></span><?php endforeach ?>
                <?php if (count($byDate[$key] ?? []) > 3): ?><span class="more-events">+<?= count($byDate[$key]) - 3 ?> more</span><?php endif ?>
            </a>
        <?php endfor ?>
    </div>
</section>
<section class="panel selected-day-panel">
    <div class="panel-heading"><div><h2><?= e(date('l, F j, Y', strtotime($selectedDate))) ?></h2><p class="muted">Tasks due on this day.</p></div><a class="text-link" href="<?= e(url('task-new')) ?>">＋ Add task</a></div>
    <?php if (empty($byDate[$selectedDate])): ?><div class="empty-state compact"><span class="empty-icon">☼</span><p>No tasks due on this day.</p></div>
    <?php else: ?><div class="list-stack"><?php foreach ($byDate[$selectedDate] as $task): ?><a class="task-row" href="<?= e(url('task-edit', ['id' => $task['task_id']])) ?>"><span class="priority-marker priority-<?= e(strtolower($task['priority'])) ?>"></span><span class="task-row-main"><strong><?= e($task['title']) ?></strong><small><?= e($task['status']) ?> · <?= e($task['category_name'] ?: 'Uncategorized') ?></small></span><span class="row-arrow">→</span></a><?php endforeach ?></div><?php endif ?>
</section>
