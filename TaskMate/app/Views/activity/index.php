<div class="page-heading"><div class="eyebrow">YOUR PROGRESS TRAIL</div><h1>Activity log</h1><p class="muted">A private timeline of the changes you’ve made.</p></div>
<section class="panel">
    <?php if (!$activities): ?><div class="empty-state"><span class="empty-icon">↗</span><h2>No activity yet</h2><p>When you create or update tasks, you’ll see it here.</p></div>
    <?php else: ?><div class="activity-timeline"><?php foreach ($activities as $activity): ?><article class="timeline-item"><span class="timeline-marker"><?= e($activity['activity_type'] === 'Completed task' ? '✓' : ($activity['activity_type'] === 'Deleted task' ? '×' : '↗')) ?></span><div class="timeline-content"><strong><?= e($activity['activity_description'] ?: $activity['activity_type']) ?></strong><span class="timeline-type"><?= e($activity['activity_type']) ?></span><time><?= e(date('F j, Y · g:i a', strtotime($activity['activity_date']))) ?></time></div></article><?php endforeach ?></div><?php endif ?>
</section>
