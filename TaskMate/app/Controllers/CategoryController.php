<?php
declare(strict_types=1);

final class CategoryController extends Controller
{
    public function __construct(private Category $categories) {}

    public function index(): void
    {
        $userId = $this->requireAuth();
        $this->render('categories/index', ['categories' => $this->categories->all($userId)]);
    }

    public function save(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $id = filter_var($_POST['category_id'] ?? null, FILTER_VALIDATE_INT) ?: null;
        $name = trim((string)($_POST['category_name'] ?? ''));
        $description = trim((string)($_POST['description'] ?? ''));
        if ($name === '' || mb_strlen($name) > 50 || mb_strlen($description) > 255) {
            flash('error', 'Category name is required and must be 50 characters or fewer; description is limited to 255 characters.');
            $this->redirect('categories');
        }
        try {
            if ($id) {
                if (!$this->categories->belongsToUser($userId, $id)) {
                    flash('error', 'Category not found.');
                } else {
                    $this->categories->update($userId, $id, $name, $description !== '' ? $description : null);
                    flash('success', 'Category updated.');
                }
            } else {
                $this->categories->create($userId, $name, $description !== '' ? $description : null);
                flash('success', 'Category added.');
            }
        } catch (PDOException $exception) {
            if ($exception->getCode() === '23000') {
                flash('error', 'You already have a category with that name.');
            } else {
                throw $exception;
            }
        }
        $this->redirect('categories');
    }

    public function delete(): void
    {
        $userId = $this->requireAuth();
        $this->postOnly();
        $id = filter_var($_POST['category_id'] ?? null, FILTER_VALIDATE_INT);
        if ($id && $this->categories->hasForeignTaskReferences($userId, $id)) {
            flash('error', 'This category is referenced by another account’s task and cannot be deleted until its ownership is corrected.');
        } elseif (!$id || !$this->categories->delete($userId, $id)) {
            flash('error', 'Category not found.');
        } else {
            flash('success', 'Category removed. Tasks in this category were kept without a category.');
        }
        $this->redirect('categories');
    }
}
