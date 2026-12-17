<div class="page-heading"><div class="eyebrow">YOUR OWN SYSTEM</div><h1>Categories</h1><p class="muted">Group related tasks so they’re easier to find.</p></div>
<div class="content-grid category-grid">
    <section class="panel">
        <div class="panel-heading"><div><h2>Create a category</h2><p class="muted">Keep your workspace organized.</p></div></div>
        <form method="post" action="<?= e(url('category-save')) ?>" class="stack-form">
            <?= csrfField() ?>
            <label>Category name <span class="required">*</span><input name="category_name" maxlength="50" required placeholder="e.g. Home, Work, Personal"></label>
            <label>Description <textarea name="description" rows="3" maxlength="255" placeholder="What belongs in this category?"></textarea></label>
            <button class="button button-primary" type="submit">＋ Add category</button>
        </form>
    </section>
    <section class="panel">
        <div class="panel-heading"><div><h2>Your categories</h2><p class="muted"><?= count($categories) ?> <?= count($categories) === 1 ? 'category' : 'categories' ?></p></div></div>
        <?php if (!$categories): ?><div class="empty-state compact"><span class="empty-icon">▦</span><p>Your categories will appear here.</p></div>
        <?php else: ?><div class="category-list">
            <?php foreach ($categories as $category): ?><article class="category-card">
                <form method="post" action="<?= e(url('category-save')) ?>" class="category-edit-form">
                    <?= csrfField() ?><input type="hidden" name="category_id" value="<?= e($category['category_id']) ?>">
                    <div class="category-fields"><label>Name<input name="category_name" maxlength="50" required value="<?= e($category['category_name']) ?>"></label><label>Description<input name="description" maxlength="255" value="<?= e($category['description'] ?? '') ?>" placeholder="Optional description"></label></div>
                    <div class="category-footer"><span><?= e($category['task_count']) ?> <?= (int)$category['task_count'] === 1 ? 'task' : 'tasks' ?></span><div class="inline-actions"><button class="text-button" type="submit">Save</button></div></div>
                </form>
                <form method="post" action="<?= e(url('category-delete')) ?>" class="category-remove" data-confirm="Delete this category? Its tasks will remain, but become uncategorized."><?= csrfField() ?><input type="hidden" name="category_id" value="<?= e($category['category_id']) ?>"><button class="text-button delete-text" type="submit">Delete</button></form>
            </article><?php endforeach ?>
        </div><?php endif ?>
    </section>
</div>
