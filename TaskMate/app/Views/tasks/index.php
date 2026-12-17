<div class="page-heading heading-with-action">
    <div><div class="eyebrow">STAY ON TRACK</div><h1>My tasks</h1><p class="muted">Keep your priorities moving forward.</p></div>
    <a class="button button-primary" href="<?= e(url('task-new')) ?>">＋ Add a task</a>
</div>
<section class="panel filter-panel">
    <form class="filter-form" method="get" action="index.php">
        <input type="hidden" name="page" value="tasks">
        <label class="search-field"><span>⌕</span><input name="search" placeholder="Search tasks..." value="<?= e($filters['search']) ?>"></label>
        <select name="category_id" aria-label="Category"><option value="">All categories</option><?php foreach ($categories as $category): ?><option value="<?= e($category['category_id']) ?>" <?= $filters['category_id'] == $category['category_id'] ? 'selected' : '' ?>><?= e($category['category_name']) ?></option><?php endforeach ?></select>
        <select name="priority" aria-label="Priority"><option value="">Any priority</option><?php foreach (['High', 'Medium', 'Low'] as $priority): ?><option <?= $filters['priority'] === $priority ? 'selected' : '' ?>><?= e($priority) ?></option><?php endforeach ?></select>
        <select name="status" aria-label="Status"><option value="">Any status</option><?php foreach (['Pending', 'In Progress', 'Completed'] as $status): ?><option <?= $filters['status'] === $status ? 'selected' : '' ?>><?= e($status) ?></option><?php endforeach ?></select>
        <button class="button button-secondary" type="submit">Filter</button>
        <?php if ($filters['search'] || $filters['category_id'] || $filters['priority'] || $filters['status']): ?><a class="clear-link" href="<?= e(url('tasks')) ?>">Clear</a><?php endif ?>
    </form>
</section>
<?php if (!$tasks): ?>
    <section class="panel empty-state"><span class="empty-icon">✓</span><h2>No tasks found</h2><p>Try changing your filters or add a new task.</p><a class="button button-primary" href="<?= e(url('task-new')) ?>">Create a task</a></section>
<?php else: ?>
<section class="task-list">
    <?php foreach ($tasks as $task): ?>
    <article class="task-card">
        <div class="task-card-main">
            <div class="task-title-line"><h2><a href="<?= e(url('task-edit', ['id' => $task['task_id']])) ?>"><?= e($task['title']) ?></a></h2><span class="status-pill status-<?= e(strtolower(str_replace(' ', '-', $task['status']))) ?>"><?= e($task['status']) ?></span></div>
            <?php if ($task['description']): ?><p class="task-description"><?= nl2br(e($task['description'])) ?></p><?php endif ?>
            <div class="task-meta"><span class="priority priority-<?= e(strtolower($task['priority'])) ?>"><i></i><?= e($task['priority']) ?></span><span><?= e($task['category_name'] ?: 'Uncategorized') ?></span><span class="<?= $task['due_date'] && $task['status'] !== 'Completed' && $task['due_date'] < date('Y-m-d') ? 'overdue-text' : '' ?>"><?= $task['due_date'] ? 'Due ' . e(date('M j, Y', strtotime($task['due_date']))) : 'No due date' ?></span></div>
        </div>
        <div class="task-actions"><a class="icon-button" title="Edit task" aria-label="Edit task" href="<?= e(url('task-edit', ['id' => $task['task_id']])) ?>">✎</a>
            <?php if ($task['status'] !== 'Completed'): ?><form method="post" action="<?= e(url('task-complete')) ?>" data-confirm="Mark this task as completed?"><?= csrfField() ?><input type="hidden" name="task_id" value="<?= e($task['task_id']) ?>"><button class="icon-button complete-button" title="Mark complete" aria-label="Mark complete" type="submit">✓</button></form><?php endif ?>
            <form method="post" action="<?= e(url('task-delete')) ?>" data-confirm="Delete this task? This cannot be undone."><?= csrfField() ?><input type="hidden" name="task_id" value="<?= e($task['task_id']) ?>"><button class="icon-button delete-button" title="Delete task" aria-label="Delete task" type="submit">×</button></form>
        </div>
    </article>
    <?php endforeach ?>
</section><?php endif ?>
