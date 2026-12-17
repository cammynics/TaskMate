<div class="page-heading"><a class="back-link" href="<?= e(url('tasks')) ?>">← Back to tasks</a><div class="eyebrow"><?= $task ? 'MAKE AN UPDATE' : 'PLAN YOUR NEXT STEP' ?></div><h1><?= $task ? 'Edit task' : 'Create a task' ?></h1><p class="muted"><?= $task ? 'Adjust the details and keep things moving.' : 'Give your task a name and a place in your plan.' ?></p></div>
<section class="panel form-panel">
    <form method="post" action="<?= e(url('task-save')) ?>" class="stack-form">
        <?= csrfField() ?>
        <?php if ($task): ?><input type="hidden" name="task_id" value="<?= e($task['task_id']) ?>"><?php endif ?>
        <label>Task title <span class="required">*</span><input name="title" maxlength="150" required autofocus value="<?= e($task['title'] ?? '') ?>" placeholder="e.g. Plan the weekly menu"></label>
        <label>Description<textarea name="description" rows="5" maxlength="60000" placeholder="Add a few details..."><?= e($task['description'] ?? '') ?></textarea></label>
        <div class="form-grid form-grid-three">
            <label>Category<select name="category_id"><option value="">Uncategorized</option><?php foreach ($categories as $category): ?><option value="<?= e($category['category_id']) ?>" <?= ($task['category_id'] ?? '') == $category['category_id'] ? 'selected' : '' ?>><?= e($category['category_name']) ?></option><?php endforeach ?></select></label>
            <label>Priority<select name="priority"><?php foreach ($priorities as $priority): ?><option <?= ($task['priority'] ?? 'Medium') === $priority ? 'selected' : '' ?>><?= e($priority) ?></option><?php endforeach ?></select></label>
            <label>Status<select name="status"><?php foreach ($statuses as $status): ?><option <?= ($task['status'] ?? 'Pending') === $status ? 'selected' : '' ?>><?= e($status) ?></option><?php endforeach ?></select></label>
        </div>
        <label class="date-label">Due date<input type="date" name="due_date" value="<?= e($task['due_date'] ?? '') ?>"></label>
        <div class="form-actions"><a class="button button-secondary" href="<?= e(url('tasks')) ?>">Cancel</a><button class="button button-primary" type="submit"><?= $task ? 'Save changes' : 'Create task' ?></button></div>
    </form>
</section>
