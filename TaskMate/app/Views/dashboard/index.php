<div class="page-heading heading-with-action">
    <div><div class="eyebrow">YOUR OVERVIEW</div><h1>Good to see you, <?= e(explode(' ', (string)($_SESSION['fullname'] ?? 'there'))[0]) ?>.</h1><p class="muted">Here’s a snapshot of what’s on your plate.</p></div>
    <a class="button button-primary" href="<?= e(url('task-new')) ?>">＋ Add a task</a>
</div>
<section class="stats-grid">
    <?php foreach ([
        ['All tasks', $stats['total'] ?? 0, 'stat-blue', 'Everything you’re tracking'],
        ['To do', $stats['pending'] ?? 0, 'stat-purple', 'Ready when you are'],
        ['In progress', $stats['in_progress'] ?? 0, 'stat-orange', 'Currently underway'],
        ['Completed', $stats['completed'] ?? 0, 'stat-green', 'Nice work so far'],
        ['Overdue', $stats['overdue'] ?? 0, 'stat-red', 'Past their due date'],
    ] as [$label, $count, $style, $hint]): ?>
        <article class="stat-card <?= e($style) ?>"><span class="stat-label"><?= e($label) ?></span><strong><?= e($count) ?></strong><span class="stat-hint"><?= e($hint) ?></span></article>
    <?php endforeach ?>
</section>
<section class="panel progress-panel">
    <div class="panel-heading"><div><h2>Task progress</h2><p class="muted">Your completed work at a glance.</p></div><span class="progress-number"><?= (int)($stats['total'] ?? 0) > 0 ? (int)round(($stats['completed'] / $stats['total']) * 100) : 0 ?>%</span></div>
    <progress class="progress-track" value="<?= (int)($stats['completed'] ?? 0) ?>" max="<?= max(1, (int)($stats['total'] ?? 0)) ?>" aria-label="Task completion progress"></progress>
</section>
<div class="content-grid">
    <section class="panel">
        <div class="panel-heading"><div><h2>Upcoming deadlines</h2><p class="muted">What’s coming up next.</p></div><a class="text-link" href="<?= e(url('calendar')) ?>">Open calendar →</a></div>
        <?php if (!$upcoming): ?><div class="empty-state compact"><span class="empty-icon">✦</span><p>No upcoming deadlines. Enjoy the breathing room.</p></div>
        <?php else: ?><div class="list-stack">
            <?php foreach ($upcoming as $task): ?><a class="task-row" href="<?= e(url('task-edit', ['id' => $task['task_id']])) ?>"><span class="due-badge"><?= e(date('M j', strtotime($task['due_date']))) ?></span><span class="task-row-main"><strong><?= e($task['title']) ?></strong><small><?= e($task['status']) ?> · <?= e($task['priority']) ?> priority</small></span><span class="row-arrow">→</span></a><?php endforeach ?>
        </div><?php endif ?>
    </section>
    <section class="panel">
        <div class="panel-heading"><div><h2>Recent activity</h2><p class="muted">A trail of what you’ve been up to.</p></div><a class="text-link" href="<?= e(url('activity')) ?>">View all →</a></div>
        <?php if (!$activities): ?><div class="empty-state compact"><span class="empty-icon">↗</span><p>Your activity will show up here.</p></div>
        <?php else: ?><div class="activity-list"><?php foreach ($activities as $activity): ?><div class="activity-item"><span class="activity-dot"></span><div><strong><?= e($activity['activity_description'] ?: $activity['activity_type']) ?></strong><small><?= e(date('M j, Y · g:i a', strtotime($activity['activity_date']))) ?></small></div></div><?php endforeach ?></div><?php endif ?>
    </section>
</div>
